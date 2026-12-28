// Bringing in a coach's program over MCP: every lift found in one call, the
// weeks kept as the coach wrote them, low-volume groups let through, and the
// draft the app reviews matching what was sent.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { SearchExercisesOutput } from "@topset/schema/mcp/searchExercises.ts";
import { ProposeProgramOutput, ValidateProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { listProposals } from "../src/services/proposalList.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { FIVE_THREE_ONE, PERCENT_BLOCK, SHEET_NAMES, WHITEBOARD_SPLIT } from "./coachPrograms.ts";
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

const as = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));
const validate = async (program: unknown, as_written = true) =>
  okOf(await (await as()).call("validate_program", { program, as_written }), ValidateProgramOutput);

describe("a coach's lifts in one lookup", () => {
  it("answers every name in order, whatever the gym has, with choices where it isn't sure", async () => {
    const out = okOf(await (await as()).call("search_exercises", { names: SHEET_NAMES }), SearchExercisesOutput);
    const named = out.named ?? [];
    expect(named.map((row) => row.asked)).toEqual(SHEET_NAMES);
    expect(named.find((row) => row.asked === "RDL")).toMatchObject({ sure: true, match: { id: "romanian-deadlift" } });
    expect(named.filter((row) => row.sure).length).toBeGreaterThanOrEqual(14);
    for (const row of named.filter((found) => !found.sure)) {
      expect(row.match).toBeNull();
      expect(row.others.length).toBeGreaterThan(0);
    }
    expect(out.headline).toMatch(/^18 lifts looked up: \d+ sure/);
    expect(out.results).toEqual([]);
  });

  it("finds nothing for words that aren't a lift, without failing the rest", async () => {
    const out = okOf(await (await as()).call("search_exercises", { names: ["Zzyzx", "Bench"] }), SearchExercisesOutput);
    expect(out.named?.[0]).toEqual({ asked: "Zzyzx", sure: false, match: null, others: [] });
    expect(out.named?.[1]?.sure).toBe(true);
  });
});

describe("a coach's program as written", () => {
  it("lets low-volume groups through with a warning, which a program of the AI's own can't", async () => {
    const brought = await validate(WHITEBOARD_SPLIT);
    expect(brought.errors).toEqual([]);
    expect(brought.valid).toBe(true);
    expect(brought.warnings.some((warning) => warning.message.startsWith("Calves "))).toBe(true);
    expect((await validate(WHITEBOARD_SPLIT, false)).errors.map((error) => error.code)).toContain("volume_under_range");
  });

  it("refuses a week twice, a percent with no max to take it of, and half an RPE point, naming the week", async () => {
    const [day] = WHITEBOARD_SPLIT.days;
    const [bench] = day?.prescriptions ?? [];
    const by_week = [
      { week: 2, sets: 4 },
      { week: 2, pct: 80 },
      { week: 3, rpe: { min: 7.5, max: 7.5 } },
    ];
    const days = [{ ...day, prescriptions: [{ ...bench, by_week }] }];
    const { errors } = await validate({ ...WHITEBOARD_SPLIT, days });
    expect(errors.map(({ code, path }) => `${code} ${path}`)).toEqual([
      "week_twice days[0].prescriptions[0].by_week[1].week",
      "pct_without_percent days[0].prescriptions[0].by_week[1].pct",
      "rpe_out_of_range days[0].prescriptions[0].by_week[2].rpe",
    ]);
  });

  it("warns of a week past the end, and of an easy week that is a deload too", async () => {
    const out = await validate({ ...PERCENT_BLOCK, weeks: 3, deload: { weeks: [3] } });
    const codes = out.warnings.map((warning) => warning.code);
    expect(out.valid).toBe(true);
    expect(codes).toContain("week_out_of_range");
    expect(codes).toContain("week_and_deload");
  });
});

describe("a coach's program sent to the app", () => {
  it("reaches the app with every week, runs week 1 as written once accepted, and an edit holds in every week", async () => {
    const mcp = await as();
    const program = { ...PERCENT_BLOCK, start_on: "2026-12-15" };
    const sent = await mcp.call("propose_program", { program, as_written: true, ...write("Your coach's four weeks.") });
    const { proposal } = okOf(sent, ProposeProgramOutput);
    const lifter = userCaller(athleteId);
    const draft = (await listProposals(database.deps, lifter, { status: "pending" })).find((p) => p.id === proposal.id);
    if (draft?.kind !== "new_program") {
      throw new Error("The draft is a new program");
    }
    const written = (days: typeof draft.payload.days) => days.flatMap((d) => d.prescriptions.map((p) => p.by_week));
    expect(written(draft.payload.days)).toEqual(
      PERCENT_BLOCK.days.flatMap((d) => d.prescriptions.map((p) => p.by_week)),
    );

    await acceptProposal(database.deps, lifter, { id: proposal.id });
    const read = okOf(await mcp.call("get_program", { detail: "full" }), GetProgramOutput);
    const squat = read.days[0]?.slots[0];
    expect(squat?.prescription).toContain("5 × 5");
    expect(squat?.weeks).toBe("week 2: 4 reps, 75%; week 3: 3 reps, 80%; week 4: 3 sets, 60%");

    const change = await mcp.call("propose_program_change", {
      program_id: read.program.id,
      base_version: read.program.version,
      title: "Four sets of squats",
      changes: [{ op: "update_prescription", slot_key: squat?.slot_key, set: { sets: 4 } }],
      ...write("Your knees asked for less."),
    });
    expect(change.isError ?? false).toBe(false);
  });

  it("takes a 5/3/1 day as one squat with a weight for each set, and reads it back that way", async () => {
    const mcp = await as();
    expect(await validate(FIVE_THREE_ONE)).toMatchObject({ valid: true, errors: [] });
    const program = { ...FIVE_THREE_ONE, start_on: "2026-12-15" };
    const sent = await mcp.call("propose_program", { program, as_written: true, ...write("Your 5/3/1 squat day.") });
    const { proposal } = okOf(sent, ProposeProgramOutput);
    await acceptProposal(database.deps, userCaller(athleteId), { id: proposal.id });
    const read = okOf(await mcp.call("get_program", { detail: "full" }), GetProgramOutput);
    expect(read.days.map((day) => day.slots.length)).toEqual([1]);
    const [squat] = read.days[0]?.slots ?? [];
    expect(squat?.prescription).toContain("65% × 5, 75% × 5, 85% × 5+");
    expect(squat?.next?.display).toContain("200 × 5, 235 × 5, 265 × 5+");
    expect(squat?.weeks).toContain("week 3: 75% × 5, 85% × 3, 95% × 1+");
  });

  it("names as_written in the error a brought program would meet without it", async () => {
    const failed = errorOf(
      await (await as()).call("propose_program", { program: WHITEBOARD_SPLIT, ...write() }),
      "invalid_input",
    );
    expect(JSON.stringify(failed)).toContain("set as_written if the lifter brought the program");
  });
});
