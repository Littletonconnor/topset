// get_program lists the drafts waiting for the lifter and the last ones
// decided, so an AI sees what it already asked before it asks again.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { rejectProposal } from "../src/services/decideProposal.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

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
