// What every AI write passes through: the idempotency key, so a retried call
// returns the first result and writes nothing, and the per-connection limits
// (10 writes a minute, 20 proposals a day). The write itself runs inside the
// guard's transaction, so a key is only kept for a write that landed.
import { createHash } from "node:crypto";
import { and, count, eq, gte, sql } from "drizzle-orm";
import type { ConnectionID } from "@topset/schema/ids.ts";
import { idempotencyKeys } from "../db/idempotency.ts";
import { proposals } from "../db/proposals.ts";
import type { Transaction } from "../db/client.ts";
import type { Caller, Deps } from "./caller.ts";
import { type Failure, failure, isFailure } from "./failures.ts";
import type { Write } from "./writes.ts";
import type { z } from "zod";

export const WRITES_PER_MINUTE = 10;
export const PROPOSALS_PER_DAY = 20;

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;

/** Every write tool's result carries warnings, so a replay can add one. */
type Result = z.ZodType<{ warnings: string[] }, { warnings: string[] }>;

export interface WriteRequest<S extends Result> {
  readonly caller: Caller;
  readonly tool: string;
  /** The tool's output schema; a replayed result is checked against it. */
  readonly output: S;
  readonly idempotencyKey: string;
  /** The whole input, hashed to notice a key reused with different input. */
  readonly input: unknown;
  /** Counts toward the 20 proposals a day. */
  readonly proposal?: boolean;
}

/** A failure inside the transaction rolls it back; this carries it out. */
class Rollback extends Error {
  /** null: a concurrent call with the same key committed first. */
  readonly refused: Failure | null;

  constructor(refused: Failure | null) {
    super(refused?.error.message ?? "idempotency key taken");
    this.refused = refused;
  }
}

const REUSED =
  "This idempotency_key was used before with different input. This is the first call's result; nothing new was written.";

function hashOf(input: unknown): string {
  return createHash("sha256").update(JSON.stringify(input)).digest("hex");
}

/** The connection a write comes through. Only AI connections write through tools. */
export function writer(caller: Caller): ConnectionID {
  const id = caller.actor.connection_id;
  if (caller.actor.kind !== "ai" || id === null) throw new Error("AI writes need an AI caller with a connection");
  return id;
}

/** A stored result is checked against the tool's output schema before it is handed back. */
function matches<S extends Result>(schema: S, value: unknown): value is z.input<S> {
  return schema.safeParse(value).success;
}

/** The first call's stored result, when this key was used before. */
async function replay<S extends Result>(deps: Deps, request: WriteRequest<S>): Promise<z.input<S> | Failure | null> {
  const { caller } = request;
  const [row] = await deps.db
    .select({ result: idempotencyKeys.result, tool: idempotencyKeys.tool, inputHash: idempotencyKeys.inputHash })
    .from(idempotencyKeys)
    .where(
      and(
        eq(idempotencyKeys.athleteId, caller.athleteId),
        eq(idempotencyKeys.connectionId, writer(caller)),
        eq(idempotencyKeys.key, request.idempotencyKey),
      ),
    );
  if (row === undefined) return null;
  if (row.tool !== request.tool) {
    return failure("invalid_input", {
      message: `idempotency_key "${request.idempotencyKey}" was already used for ${row.tool}.`,
      fix: "Use a new idempotency_key for a new write.",
    });
  }
  const result = row.result;
  if (!matches(request.output, result))
    throw new Error(`Stored result for ${request.tool} no longer matches its schema`);
  if (row.inputHash === hashOf(request.input)) return result;
  return { ...result, warnings: [...result.warnings, REUSED] };
}

/**
 * The per-connection limits, counted inside the write's transaction after a
 * lock on the connection, so parallel calls queue here and each one counts
 * the writes the others committed.
 */
async function rateLimited(tx: Transaction, request: WriteRequest<Result>, at: Date): Promise<Failure | null> {
  const { caller } = request;
  await tx.execute(sql`select pg_advisory_xact_lock(hashtext(${`${caller.athleteId}:${writer(caller)}`}))`);
  const connection = writer(caller);
  const now = at.getTime();
  const [writes] = await tx
    .select({ n: count() })
    .from(idempotencyKeys)
    .where(
      and(
        eq(idempotencyKeys.athleteId, caller.athleteId),
        eq(idempotencyKeys.connectionId, connection),
        gte(idempotencyKeys.createdAt, new Date(now - MINUTE_MS)),
      ),
    );
  if ((writes?.n ?? 0) >= WRITES_PER_MINUTE) {
    return failure(
      "rate_limited",
      {
        message: `More than ${WRITES_PER_MINUTE} writes in a minute.`,
        fix: "Wait details.retry_after_s seconds, then retry with the same idempotency_key.",
      },
      { retry_after_s: 60 },
    );
  }
  if (request.proposal !== true) return null;
  const [made] = await tx
    .select({ n: count() })
    .from(proposals)
    .where(
      and(
        eq(proposals.athleteId, caller.athleteId),
        eq(proposals.connectionId, connection),
        gte(proposals.createdAt, new Date(now - DAY_MS)),
      ),
    );
  if ((made?.n ?? 0) < PROPOSALS_PER_DAY) return null;
  return failure(
    "rate_limited",
    {
      message: `More than ${PROPOSALS_PER_DAY} proposals in a day.`,
      fix: "Wait until tomorrow, or batch changes into one proposal.",
    },
    { retry_after_s: Math.round(DAY_MS / 1000) },
  );
}

/**
 * Runs one AI write at most once per idempotency key. A replay returns the
 * stored result; a failure writes nothing and keeps no key, so the call can be
 * fixed and sent again with the same key.
 */
export async function guardedWrite<S extends Result>(
  deps: Deps,
  request: WriteRequest<S>,
  write: (context: Write) => Promise<z.input<S> | Failure>,
): Promise<z.input<S> | Failure> {
  const { caller } = request;
  const earlier = await replay(deps, request);
  if (earlier !== null) return earlier;
  const now = deps.now();
  try {
    return await deps.db.transaction(async (tx) => {
      const limited = await rateLimited(tx, request, now);
      if (limited !== null) throw new Rollback(limited);
      const claimed = await tx
        .insert(idempotencyKeys)
        .values({
          athleteId: caller.athleteId,
          connectionId: writer(caller),
          key: request.idempotencyKey,
          tool: request.tool,
          inputHash: hashOf(request.input),
          result: {},
          createdAt: now,
        })
        .onConflictDoNothing()
        .returning({ key: idempotencyKeys.key });
      // A concurrent call with the same key committed first: hand back what it stored.
      if (claimed.length === 0) throw new Rollback(null);
      const result = await write({ tx, caller, now });
      if (isFailure(result)) throw new Rollback(result);
      await tx
        .update(idempotencyKeys)
        .set({ result })
        .where(
          and(
            eq(idempotencyKeys.athleteId, caller.athleteId),
            eq(idempotencyKeys.connectionId, writer(caller)),
            eq(idempotencyKeys.key, request.idempotencyKey),
          ),
        );
      return result;
    });
  } catch (err) {
    if (!(err instanceof Rollback)) throw err;
    if (err.refused !== null) return err.refused;
    const replayed = await replay(deps, request);
    if (replayed === null) throw new Error(`idempotency key ${request.idempotencyKey} vanished`, { cause: err });
    return replayed;
  }
}
