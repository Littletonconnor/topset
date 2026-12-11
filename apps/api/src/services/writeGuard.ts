// What every AI write passes through: the idempotency key, so a retried call
// returns the first result and writes nothing, and the per-connection limits
// (10 writes a minute, 20 proposals a day). The write itself runs inside the
// guard's transaction, so a key is only kept for a write that landed.
import { createHash } from "node:crypto";
import { and, eq } from "drizzle-orm";
import { idempotencyKeys } from "../db/idempotency.ts";
import type { Transaction } from "../db/client.ts";
import { writer } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { rateLimited } from "./rateLimits.ts";
import type { Write } from "./writes.ts";
import type { z } from "zod";

/** Every write tool's result carries warnings, so a replay can add one. */
type Result = z.ZodType<{ warnings: string[] }, { warnings: string[] }>;

export interface WriteRequest<S extends Result> {
  readonly tool: string;
  /** The tool's output schema; a replayed result is checked against it. */
  readonly output: S;
  readonly idempotencyKey: string;
  /** The whole input, hashed to notice a key reused with different input. */
  readonly input: unknown;
  /** Counts toward the 20 proposals a day. */
  readonly proposal?: boolean;
  /** The write itself, inside the guard's transaction. */
  readonly run: (context: Write) => Promise<z.input<S> | Failure>;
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

/** A stored result is checked against the tool's output schema before it is handed back. */
function matches<S extends Result>(schema: S, value: unknown): value is z.input<S> {
  return schema.safeParse(value).success;
}

/** The first call's stored result, when this key was used before. */
async function replay<S extends Result>(
  deps: Deps,
  caller: Caller,
  request: WriteRequest<S>,
): Promise<z.input<S> | Failure | null> {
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
  if (row === undefined) {
    return null;
  }
  if (row.tool !== request.tool) {
    return failure("invalid_input", {
      message: `idempotency_key "${request.idempotencyKey}" was already used for ${row.tool}.`,
      fix: "Use a new idempotency_key for a new write.",
    });
  }
  const result = row.result;
  if (!matches(request.output, result)) {
    throw new Error(`Stored result for ${request.tool} no longer matches its schema`);
  }
  if (row.inputHash === hashOf(request.input)) {
    return result;
  }
  return { ...result, warnings: [...result.warnings, REUSED] };
}

/** Claims the key, runs the write and stores its result, all in one transaction; a failure rolls it back. */
async function claimAndRun<S extends Result>(
  tx: Transaction,
  caller: Caller,
  request: WriteRequest<S> & { readonly now: Date },
): Promise<z.input<S>> {
  const { now } = request;
  const limited = await rateLimited(tx, caller, { proposal: request.proposal === true, at: now });
  if (limited !== null) {
    throw new Rollback(limited);
  }
  const key = and(
    eq(idempotencyKeys.athleteId, caller.athleteId),
    eq(idempotencyKeys.connectionId, writer(caller)),
    eq(idempotencyKeys.key, request.idempotencyKey),
  );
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
  if (claimed.length === 0) {
    throw new Rollback(null);
  }
  const result = await request.run({ tx, caller, now });
  if (isFailure(result)) {
    throw new Rollback(result);
  }
  await tx.update(idempotencyKeys).set({ result }).where(key);
  return result;
}

/**
 * Runs one AI write at most once per idempotency key. A replay returns the
 * stored result; a failure writes nothing and keeps no key, so the call can be
 * fixed and sent again with the same key.
 */
export async function guardedWrite<S extends Result>(
  deps: Deps,
  caller: Caller,
  request: WriteRequest<S>,
): Promise<z.input<S> | Failure> {
  const earlier = await replay(deps, caller, request);
  if (earlier !== null) {
    return earlier;
  }
  const now = deps.now();
  try {
    return await deps.db.transaction(async (tx) => claimAndRun(tx, caller, { ...request, now }));
  } catch (error) {
    if (!(error instanceof Rollback)) {
      throw error;
    }
    if (error.refused !== null) {
      return error.refused;
    }
    const replayed = await replay(deps, caller, request);
    if (replayed === null) {
      throw new Error(`idempotency key ${request.idempotencyKey} vanished`, { cause: error });
    }
    return replayed;
  }
}
