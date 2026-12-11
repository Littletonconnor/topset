// withdraw_proposal: an AI pulls back its own pending draft, say after the
// lifter says no in chat. Withdrawing twice is harmless, so there is no key.
import type { WithdrawProposalInput, WithdrawProposalOutput } from "@topset/schema/mcp/writeProgram.ts";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import { recordChange } from "./changes.ts";
import { lockProposal, notPending, setStatus } from "./decideProposal.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { dropDrafts, sweepProposals } from "./proposals.ts";
import { lintFields } from "./voiceLint.ts";
import { writer } from "./caller.ts";

type Input = z.infer<typeof WithdrawProposalInput>;
type Output = z.input<typeof WithdrawProposalOutput>;

export async function withdrawProposal(deps: Deps, caller: Caller, input: Input): Promise<Output | Failure> {
  const lint = lintFields({ reason: input.reason });
  if (lint !== null) {
    return lint;
  }
  const now = deps.now();
  return deps.db.transaction(async (tx) => {
    await sweepProposals({ tx, caller, now });
    const row = await lockProposal(tx, caller, input.proposal_id);
    if (row === null) {
      return failure("not_found", {
        message: `No proposal with id ${input.proposal_id}.`,
        fix: "Use a proposal id from get_program.",
      });
    }
    if (row.connectionId !== writer(caller)) {
      return failure("not_owner", {
        message: `"${row.title}" was proposed by ${row.author.name}, not this connection.`,
        fix: "Withdraw only your own proposals.",
      });
    }
    const done = { status: "withdrawn" as const, proposal: { id: row.id, kind: row.kind } };
    if (row.status === "withdrawn") {
      return done;
    }
    if (row.status !== "pending") {
      return notPending(row);
    }
    await setStatus({ tx, caller, now }, row, {
      status: "withdrawn",
      decidedAt: now,
      decidedBy: caller.actor,
      decisionNote: input.reason,
    });
    if (row.kind === "new_program") {
      await dropDrafts({ tx, caller, now }, [row.programId]);
    }
    await recordChange(
      { tx, caller, now },
      {
        action: "proposal.decided",
        entity: { type: "proposal", id: row.id },
        summary: `${caller.actor.name} withdrew: ${row.title}`,
        reason: input.reason,
        before: { status: "pending" },
        after: { status: "withdrawn" },
        undoable: false,
      },
    );
    return done;
  });
}
