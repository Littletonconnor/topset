// get_program lists the drafts waiting for the lifter and the last ones
// decided, so an AI sees what it already asked before it asks again. The app
// reads a new program's draft with every day and slot keyed.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { ProposeProgramOutput, ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { rejectProposal } from "../src/services/decideProposal.ts";
import { listProposals } from "../src/services/proposalList.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { PROGRAM_SPEC } from "./programSpec.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

describe("get_program proposals", () => {
  it("lists a draft as pending, then as recently rejected", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const empty = okOf(await mcp.call("get_program", {}), GetProgramOutput);
    expect(empty.proposals).toEqual({ pending: [], recent: [] });
    const adjustment = { date: "2026-12-17", changes: [{ op: "change_sets", delta: -1 }], ...write() };
    const out = okOf(await mcp.call("propose_session_adjustment", adjustment), ProposeSessionAdjustmentOutput);
    const pending = okOf(await mcp.call("get_program", {}), GetProgramOutput).proposals;
    expect(pending.pending).toEqual([
      expect.objectContaining({ id: out.proposal.id, author: "Claude", base_version: 1 }),
    ]);
    await rejectProposal(database.deps, userCaller(athleteId), { id: out.proposal.id, note: null });
    const decided = okOf(await mcp.call("get_program", {}), GetProgramOutput).proposals;
    expect(decided.pending).toEqual([]);
    expect(decided.recent).toEqual([
      expect.objectContaining({ id: out.proposal.id, status: "rejected", decided: "2026-12-15", result_version: null }),
    ]);
  });
});

describe("propose_program payload", () => {
  it("sends the app the draft's days keyed, one slot per exercise", async () => {
    // A lifter of its own, so this draft stays out of the list above.
    const other = seededAthleteId(2);
    await seedWeek3(database.deps, { id: other, name: "Ana" });
    const mcp = mcpAs(database.deps, await connectAi(database.deps, other));
    const out = okOf(await mcp.call("propose_program", { program: PROGRAM_SPEC, ...write() }), ProposeProgramOutput);
    const pending = await listProposals(database.deps, userCaller(other), { status: "pending" });
    const draft = pending.find((p) => p.id === out.proposal.id);
    if (draft?.kind !== "new_program") {
      throw new Error("The draft is a new program");
    }
    const slots = draft.payload.days.flatMap((day) => day.prescriptions.map((p) => p.slot_key));
    expect(draft.payload.days.map((day) => day.day_key)).not.toContain(undefined);
    expect(slots).not.toContain(undefined);
    expect(new Set(slots).size).toBe(slots.length);
  });
});
