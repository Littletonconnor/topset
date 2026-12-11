// The per-connection limits on AI writes: 10 writes a minute and 20 proposals
// a day, so a looping agent can't flood the lifter's plan or change log.
import { and, count, eq, gte, sql } from "drizzle-orm";
import { idempotencyKeys } from "../db/idempotency.ts";
import { proposals } from "../db/proposals.ts";
import type { Transaction } from "../db/client.ts";
import { writer } from "./caller.ts";
import type { Caller } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

export const WRITES_PER_MINUTE = 10;
export const PROPOSALS_PER_DAY = 20;

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;

/**
 * The per-connection limits, counted inside the write's transaction after a
 * lock on the connection, so parallel calls queue here and each one counts
 * the writes the others committed.
 */
export async function rateLimited(
  tx: Transaction,
  caller: Caller,
  request: { readonly proposal: boolean; readonly at: Date },
): Promise<Failure | null> {
  await tx.execute(sql`select pg_advisory_xact_lock(hashtext(${`${caller.athleteId}:${writer(caller)}`}))`);
  const connection = writer(caller);
  const now = request.at.getTime();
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
  if (!request.proposal) {
    return null;
  }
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
  if ((made?.n ?? 0) < PROPOSALS_PER_DAY) {
    return null;
  }
  return failure(
    "rate_limited",
    {
      message: `More than ${PROPOSALS_PER_DAY} proposals in a day.`,
      fix: "Wait until tomorrow, or batch changes into one proposal.",
    },
    { retry_after_s: Math.round(DAY_MS / 1000) },
  );
}
