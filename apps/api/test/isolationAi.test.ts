// The isolation suite for AI writes: an AI connected to one athlete can never
// see, decide, withdraw or undo another athlete's drafts and changes. Ana and
// Ben are seeded identically, as in isolation.test.ts.
import { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import { ListChangesInput, ListReportsInput } from "@topset/schema/mcp/readHistory.ts";
import { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { listChanges } from "../src/services/changeLog.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { isFailure } from "../src/services/failures.ts";
import { listProposals } from "../src/services/proposals.ts";
import { proposeSessionAdjustment } from "../src/services/proposeAdjustment.ts";
import { listReports } from "../src/services/reportList.ts";
import { undoChange } from "../src/services/revertChange.ts";
import { withdrawProposal } from "../src/services/withdrawProposal.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;
const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => database.drop());

describe("AI writes", () => {
  it("never reach another athlete's proposals or change log", async () => {
    const anaAi = await connectAi(database.deps, ana.athleteId);
    const benAi = await connectAi(database.deps, ben.athleteId);
    const adjustment = ProposeSessionAdjustmentInput.parse({
      date: "2026-12-17",
      changes: [{ op: "scale_load", pct: -10 }],
      reason: "Short on sleep this week",
      idempotency_key: "iso-1",
    });
    const drafted = await proposeSessionAdjustment(database.deps, anaAi, adjustment);
    if (isFailure(drafted)) {
      throw new Error(drafted.error.message);
    }
    const id = ProposalID.parse(drafted.proposal.id);
    expect(await acceptProposal(database.deps, ben, { id })).toMatchObject({ error: { code: "not_found" } });
    const withdraw = { proposal_id: id, reason: "Not mine to withdraw" };
    expect(await withdrawProposal(database.deps, benAi, withdraw)).toMatchObject({ error: { code: "not_found" } });
    expect((await listProposals(database.deps, ben, { status: "all" })).map((p) => p.id)).not.toContain(id);
    const change = drafted.change_id ?? "";
    expect(await undoChange(database.deps, ben, { id: ChangeID.parse(change) })).toMatchObject({
      error: { code: "not_found" },
    });
    const changes = await listChanges(database.deps, benAi, ListChangesInput.parse({}));
    expect("changes" in changes && changes.changes.map((row) => row.id)).not.toContain(change);
    const reports = await listReports(database.deps, benAi, ListReportsInput.parse({}));
    expect("reports" in reports && reports.reports).toEqual([]);
  });
});
