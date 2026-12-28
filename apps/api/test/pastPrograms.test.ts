// Looking back on a program that is over: last_block in every read, a recap
// saved on it, and get_program listing it. The lifter ran the week3 program
// from 30 November and starts another one on 15 December, the suite's today.
import { and, eq } from "drizzle-orm";
import type { ProgramID } from "@topset/schema/ids.ts";
import { GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import { SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { programs } from "../src/db/programs.ts";
import { userCaller } from "../src/services/caller.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { newProgramUpload, seededDays } from "./programUploads.ts";

const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
let database: TestDatabase;
let first: ProgramID;

beforeEach(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  const active = await getActiveProgram(database.deps, lifter);
  if (active === null) {
    throw new Error("week3 seeds an active program");
  }
  first = active.program.id;
});

afterEach(async () => database.drop());

const ai = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));

/** The phone stops the first program; `endedOn` null is a stop the phone hasn't sent yet. */
const stopFirst = async (endedOn: string | null) =>
  database.deps.db
    .update(programs)
    .set({ status: "inactive", endedOn, updatedAt: database.deps.now() })
    .where(and(eq(programs.athleteId, athleteId), eq(programs.id, first)));

async function startAnother(startedOn: string) {
  const days = await seededDays(database.deps, lifter);
  await stopFirst(startedOn);
  const next = { ...newProgramUpload(days, "active"), started_on: startedOn };
  expect(await saveProgram(database.deps, lifter, next)).toBeNull();
  return next;
}

describe("the last program", () => {
  it("is read by last_block up to the day before the next one, in the summary and the sessions", async () => {
    await startAnother("2026-12-15");
    const mcp = await ai();
    const summary = okOf(
      await mcp.call("get_training_summary", { period: "last_block", series: true }),
      GetTrainingSummaryOutput,
    );
    expect(summary.period).toEqual({ label: "Last program", from: "2026-11-30", to: "2026-12-14" });
    expect(summary.program).toMatchObject({ id: first, week: 3 });
    // Nine workouts done of the nine planned before it stopped, not of the twelve weeks it was written for.
    expect(summary.adherence).toMatchObject({ sessions_done: 9, sessions_planned: 9 });
    expect(summary.weeks?.map((week) => [week.week, week.sessions_done, week.sessions_planned])).toEqual([
      [1, 4, 4],
      [2, 4, 4],
      [3, 1, 1],
    ]);
    const sessions = okOf(await mcp.call("get_sessions", { period: "last_block" }), GetSessionsOutput);
    expect(sessions.sessions).toHaveLength(9);
  });

  it("takes a recap under its own name while another program runs", async () => {
    await startAnother("2026-12-15");
    const name = (await getActiveProgram(database.deps, lifter))?.program.name;
    const report = {
      kind: "block",
      period: "last_block",
      headline: "Every lift moved up before the switch",
      lifts: [{ exercise_id: "back-squat", comment: "Moved up every week at the same effort." }],
      next: "Carry the same squat loads into the new program.",
    };
    const saved = okOf(await (await ai()).call("save_report", { ...report, ...write() }), SaveReportOutput);
    expect(saved.report.title).toMatch(/ · recap$/);
    expect(saved.report.title).not.toContain(name);
    expect(saved.report.period).toEqual({ from: "2026-11-30", to: "2026-12-14" });
  });

  it("is listed by get_program and read whole by its id, with nothing next in it", async () => {
    const next = await startAnother("2026-12-15");
    const mcp = await ai();
    const running = okOf(await mcp.call("get_program"), GetProgramOutput);
    expect(running.program.id).toBe(next.id);
    expect(running.past).toEqual([
      expect.objectContaining({ id: first, started_on: "2026-11-30", ended_on: "2026-12-14", weeks: 12 }),
    ]);
    const old = okOf(await mcp.call("get_program", { program_id: first }), GetProgramOutput);
    expect(old.headline).toMatch(/Ran 30 Nov – 14 Dec\.$/);
    expect(old.position).toBeNull();
  });
});

describe("which program is the last one", () => {
  it("is named when no program runs, so the AI can still open it", async () => {
    await stopFirst(null);
    const mcp = await ai();
    const none = errorOf(await mcp.call("get_program"), "not_found");
    expect(none.details?.past).toEqual([expect.objectContaining({ id: first, ended_on: "2026-12-15" })]);
    const summary = okOf(await mcp.call("get_training_summary", { period: "last_block" }), GetTrainingSummaryOutput);
    expect(summary.period.to).toBe("2026-12-15");
  });

  it("is the running program once its weeks are over", async () => {
    const later = { ...database.deps, now: () => new Date("2027-02-24T18:00:00Z") };
    const mcp = mcpAs(later, await connectAi(later, athleteId));
    const summary = okOf(await mcp.call("get_training_summary", { period: "last_block" }), GetTrainingSummaryOutput);
    expect(summary.period).toMatchObject({ from: "2026-11-30", to: "2027-02-21" });
  });

  it("is never one the lifter didn't train on, nor another lifter's", async () => {
    const days = await seededDays(database.deps, lifter);
    const untrained = { ...newProgramUpload(days), started_on: "2026-12-01", ended_on: "2026-12-10" };
    expect(await saveProgram(database.deps, lifter, untrained)).toBeNull();
    const other = seededAthleteId(2);
    await seedWeek3(database.deps, { id: other, name: "Ben" });
    await database.deps.db.update(programs).set({ status: "inactive" }).where(eq(programs.athleteId, other));
    const mcp = await ai();
    errorOf(await mcp.call("get_training_summary", { period: "last_block" }), "not_found");
    expect(okOf(await mcp.call("get_program"), GetProgramOutput).past).toEqual([]);
  });
});
