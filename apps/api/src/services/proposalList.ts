// The app's list of AI drafts. Reading it also ends the drafts the world has
// moved past, so a phone never shows one that can no longer be accepted.
import { and, desc, eq, inArray, or } from "drizzle-orm";
import type { Proposal } from "@topset/schema/audit.ts";
import type { Database, Transaction } from "../db/client.ts";
import { proposals } from "../db/proposals.ts";
import type { Caller, Deps } from "./caller.ts";
import { expiredBy, staleDrafts, sweepProposals, toProposal } from "./proposals.ts";
import type { ProposalRow } from "./proposals.ts";

/** Whether any pending draft has expired or gone stale, so a sweep has something to end. */
async function needsSweep(deps: Deps, caller: Caller, now: Date): Promise<boolean> {
  const [row] = await deps.db
    .select({ id: proposals.id })
    .from(proposals)
    .where(or(expiredBy(caller, now), inArray(proposals.id, staleDrafts(deps.db, caller))))
    .limit(1);
  return row !== undefined;
}

async function draftRows(
  db: Database | Transaction,
  caller: Caller,
  status: Proposal["status"] | "all",
): Promise<ProposalRow[]> {
  return db
    .select()
    .from(proposals)
    .where(and(eq(proposals.athleteId, caller.athleteId), status === "all" ? undefined : eq(proposals.status, status)))
    .orderBy(desc(proposals.createdAt))
    .limit(50);
}

/**
 * The caller's drafts, newest first: pending only by default. Ends expired
 * and stale ones first. The app asks every minute it is open and there is
 * almost never one to end, so the usual answer is two reads side by side and
 * no transaction.
 */
export async function listProposals(
  deps: Deps,
  caller: Caller,
  filter: { readonly status: Proposal["status"] | "all" },
): Promise<Proposal[]> {
  const now = deps.now();
  const [rows, ended] = await Promise.all([draftRows(deps.db, caller, filter.status), needsSweep(deps, caller, now)]);
  if (!ended) {
    return rows.map(toProposal);
  }
  return deps.db.transaction(async (tx) => {
    await sweepProposals({ tx, caller, now });
    return (await draftRows(tx, caller, filter.status)).map(toProposal);
  });
}
