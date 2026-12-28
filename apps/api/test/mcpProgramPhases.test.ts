// A new program in several phases over MCP: every phase checked, one draft with
// all of them, and get_program naming the phases once the phone has stored them.
import { ChangeID } from "@topset/schema/ids.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { ProposeProgramOutput, ValidateProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { newId } from "../src/services/ids.ts";
import { listPrograms } from "../src/services/programList.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { undoChange } from "../src/services/revertChange.ts";
import { listProposals } from "../src/services/proposalList.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { UPPER_LOWER_DAYS } from "./programSpec.ts";
import { newProgramUpload } from "./programUploads.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const HEAVY = [
  {
    name: "Squat",
    weekday: "mon",
    prescriptions: [
      { exercise_id: "back-squat", sets: 5, reps: { min: 3, max: 5 }, target: { kind: "load", load_lb: 281 } },
    ],
  },
];
const PROGRAM = {
  name: "Winter Strength",
  goal: "strength",
  weeks: 4,
  start_on: "2026-12-21",
  phase_name: "More Reps",
  days: UPPER_LOWER_DAYS,
  later_phases: [
    { name: "Heavier", weeks: 4, days: HEAVY },
    { name: "Peak", weeks: 3, days: HEAVY },
  ],
};
const as = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));

async function propose() {
  const mcp = await as();
  const sent = okOf(await mcp.call("propose_program", { program: PROGRAM, ...write() }), ProposeProgramOutput);
  const drafts = await listProposals(database.deps, lifter, { status: "pending" });
  const draft = drafts.find((one) => one.id === sent.proposal.id);
  if (draft?.kind !== "new_program" || draft.program_id === null) {
    throw new Error("The draft is a new program");
  }
  return { mcp, sent, draft, programId: draft.program_id };
}

/** A later phase as the phone stores it once the lifter accepts. */
async function storePhase(series: ProgramID, number: number, startedOn: string) {
  const active = await getActiveProgram(database.deps, lifter);
  const upload = {
    ...newProgramUpload(active?.version.days ?? []),
    name: PROGRAM.name,
    started_on: startedOn,
    phase: { series_id: series, number, of: 3, name: number === 2 ? "Heavier" : "Peak" },
  };
  expect(await saveProgram(database.deps, lifter, upload)).toBeNull();
  return upload;
}

describe("a program in phases", () => {
  it("is checked in every phase, each finding naming its phase, and a light phase only warns", async () => {
    const mcp = await as();
    const good = okOf(await mcp.call("validate_program", { program: PROGRAM }), ValidateProgramOutput);
    expect(good.errors).toEqual([]);
    expect(good.headline).toMatch(/^3 phases\. The first: Valid/);
    expect(
      good.warnings.some((one) => one.path.startsWith("later_phases[1].") && one.message.startsWith("Peak: ")),
    ).toBe(true);
    expect(good.normalized.loads_snapped.map((one) => one.path)).toContain("later_phases[0].days[0].prescriptions[0]");

    const deload = { weeks: [9] };
    const later_phases = [{ ...PROGRAM.later_phases[0], deload }];
    const bad = okOf(
      await mcp.call("validate_program", { program: { ...PROGRAM, later_phases } }),
      ValidateProgramOutput,
    );
    expect(bad.valid).toBe(false);
    expect(bad.errors.map((one) => one.path)).toEqual(["later_phases[0].deload.weeks"]);
  });

  it("reaches the app as one draft with every phase keyed, and says when each starts", async () => {
    const { sent, draft } = await propose();
    expect(sent.message).toContain("Then Heavier on 18 Jan, Peak on 15 Feb, each when the one before it ends.");
    expect(draft.payload.later_phases?.map((phase) => phase.days[0]?.day_key)).toEqual(["squat", "squat"]);
    expect(draft.payload.later_phases?.[0]?.days[0]?.prescriptions[0]).toMatchObject({
      slot_key: "squat.1",
      target: { kind: "load", load_lb: 280 },
    });
    expect(draft.diff.items.map((item) => item.where)).toEqual([
      "Upper A",
      "Lower A",
      "Upper B",
      "Lower B",
      "Heavier: Squat",
      "Peak: Squat",
    ]);
  });

  it("lists its phases in order once accepted, and reads one to come", async () => {
    const { mcp, draft, programId } = await propose();
    await acceptProposal(database.deps, lifter, { id: draft.id });
    const heavier = await storePhase(programId, 2, "2027-01-18");
    await storePhase(programId, 3, "2027-02-15");

    const read = okOf(await mcp.call("get_program", {}), GetProgramOutput);
    expect(read.program.phase).toEqual({ number: 1, of: 3, name: "More Reps" });
    expect(read.headline).toContain("Phase 1 of 3, More Reps.");
    expect(read.phases.map(({ number, name, starts_on }) => [number, name, starts_on])).toEqual([
      [1, "More Reps", "2026-12-21"],
      [2, "Heavier", "2027-01-18"],
      [3, "Peak", "2027-02-15"],
    ]);
    const next = okOf(await mcp.call("get_program", { program_id: heavier.id }), GetProgramOutput);
    expect(next.headline).toContain("Phase 2 of 3, Heavier. Not started");
  });
});

describe("the later phases a phone stores", () => {
  it("stay phases when a phone from before phases sends one", async () => {
    const { programId } = await propose();
    const heavier = await storePhase(programId, 2, "2027-01-18");
    const { phase: _, ...older } = heavier;
    expect(await saveProgram(database.deps, lifter, { ...older, versions: [], changes: [] })).toBeNull();
    const stored = await listPrograms(database.deps, lifter);
    expect(stored.find((one) => one.program.id === heavier.id)?.program.phase).toEqual(heavier.phase);
  });

  it("end when the lifter takes the program back, so no phone waits for them", async () => {
    const { draft, programId } = await propose();
    const changeId = newId("chg", ChangeID);
    await acceptProposal(database.deps, lifter, { id: draft.id, ids: { change_id: changeId } });
    const heavier = await storePhase(programId, 2, "2027-01-18");
    await undoChange(database.deps, lifter, { id: changeId });
    const stored = await listPrograms(database.deps, lifter);
    expect(stored.find((one) => one.program.id === heavier.id)?.program.ended_on).toBe("2026-12-15");
  });
});
