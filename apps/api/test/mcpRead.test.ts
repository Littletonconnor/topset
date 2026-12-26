// The read tools over real HTTP, against the week3 seed on Tuesday 15 Dec 2026. Each
// answer must match its output schema, carry the same JSON as text, and say what the seed says.
import { readFileSync } from "node:fs";
import * as body from "@topset/schema/mcp/readBody.ts";
import * as plan from "@topset/schema/mcp/readPlan.ts";
import * as search from "@topset/schema/mcp/searchExercises.ts";
import { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import * as training from "@topset/schema/mcp/readTraining.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const READS = [
  "get_athlete",
  "get_training_summary",
  "get_sessions",
  "get_exercise_progress",
  "get_readiness",
  "get_program",
  "search_exercises",
];

const Generated = z.object({ tools: z.array(z.object({ name: z.string(), scope: z.string() }).loose()) });
const Listed = z.array(z.object({ name: z.string(), title: z.string(), annotations: z.unknown() }).loose());

let database: TestDatabase;
let served: Served;
let mcp: ReturnType<typeof mcpOverHttp>;
const athlete = { id: seededAthleteId(1), name: "Sam" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, athlete);
  served = await serveApp(database.deps);
  mcp = mcpOverHttp(served.url, devToken(athlete.id));
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

/** Calls a tool that must succeed, checks the text block repeats structuredContent, and parses it by the contract. */
async function read<S extends z.ZodType>(name: string, output: S, args: unknown = {}): Promise<z.output<S>> {
  const result = await mcp.call(name, args);
  expect(result.isError ?? false).toBe(false);
  expect(JSON.parse(result.content[0]?.text ?? "null")).toEqual(result.structuredContent);
  return output.parse(result.structuredContent);
}

const summary = async (args: unknown = {}) => read("get_training_summary", GetTrainingSummaryOutput, args);
const sessions = async (args: unknown = {}) => read("get_sessions", training.GetSessionsOutput, args);

describe("tools/list", () => {
  it("lists the seven reads in contract order, exactly as mcp-tools.json defines them", async () => {
    const listed = Listed.parse(await mcp.listTools()).filter((tool) => READS.includes(tool.name));
    expect(listed.map((tool) => tool.name)).toEqual(READS);
    const file = new URL("../../../packages/schema/mcp-tools.json", import.meta.url);
    const generated = Generated.parse(JSON.parse(readFileSync(file, "utf8")));
    const definitions = generated.tools.map(({ scope: _scope, audience: _audience, ...definition }) => definition);
    expect(listed).toEqual(definitions.filter((definition) => READS.includes(definition.name)));
  });

  it("marks every read read-only, not destructive, idempotent and closed-world, with a title", async () => {
    const listed = Listed.parse(await mcp.listTools()).filter((tool) => READS.includes(tool.name));
    expect(listed.map((tool) => tool.annotations)).toEqual(
      listed.map((tool) => ({
        title: tool.title,
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false,
      })),
    );
  });

  it("marks destructive every write that replaces, cancels, ends or undoes something", async () => {
    // Claude's and ChatGPT's directories require each hint set, and destructive
    // for anything but a purely additive write, undoable or not.
    const writes = Listed.parse(await mcp.listTools()).filter((tool) => !READS.includes(tool.name));
    const hints = z.object({ readOnlyHint: z.boolean(), destructiveHint: z.boolean() }).loose();
    const destructive = writes
      .filter((tool) => !hints.parse(tool.annotations).readOnlyHint)
      .filter((tool) => hints.parse(tool.annotations).destructiveHint)
      .map((tool) => tool.name)
      .toSorted();
    expect(destructive).toEqual([
      "propose_program",
      "propose_program_change",
      "propose_session_adjustment",
      "resolve_insight",
      "revert_change",
      "save_report",
      "update_insight",
      "withdraw_proposal",
    ]);
  });
});

describe("get_training_summary", () => {
  it("this week so far: PR lifts first, the program week, and a partial-week caveat", async () => {
    const out = await summary();
    expect(out.period).toEqual({ label: "Week 3", from: "2026-12-14", to: "2026-12-20" });
    expect(out.program).toMatchObject({ name: "Upper/Lower Strength", week: 3, of: 12 });
    expect(out.lifts.map((lift) => lift.exercise.id)).toEqual(["barbell-bench-press", "barbell-row"]);
    expect(out.lifts[0]?.e1rm?.display).toBe("Est. max 294 (+7)");
    expect(out.caveats[0]).toBe(
      "Week 3 runs to 20 Dec; figures count only what's logged so far, so hard sets read low until it ends.",
    );
    expect(out.recovery?.days).toBeUndefined();
  });

  it("the block with series: block weeks, weekly e1RM and a readiness strip", async () => {
    const out = await summary({ period: "this_block", series: true });
    expect(out.weeks?.map((week) => week.week)).toEqual([1, 2, 3]);
    expect(out.lifts[0]?.e1rm_by_week).toHaveLength(3);
    expect(out.recovery?.days?.length).toBeGreaterThan(0);
  });

  it("volume by muscle names muscles, not groups", async () => {
    const out = await summary({ period: "last_28_days", volume_by: "muscle" });
    expect(out.volume.every((row) => "muscle" in row && !("group" in row))).toBe(true);
  });
});

describe("get_sessions", () => {
  it("newest first, with each exercise's prescription and PRs", async () => {
    const [latest] = (await sessions({ limit: 1 })).sessions;
    expect(latest).toMatchObject({ name: "Upper A", date: "2026-12-14" });
    expect(latest?.exercises[0]).toMatchObject({ prescribed: "3 × 6–8 @ 7–8 · 2:30", prs: ["e1rm", "load"] });
    expect(latest?.exercises[0]?.sets).toBeUndefined();
  });

  it("pages with an opaque cursor, never repeating a session", async () => {
    const first = await sessions({ limit: 4 });
    const second = await sessions({ limit: 4, cursor: first.next_cursor });
    const ids = [...first.sessions, ...second.sessions].map((session) => session.id);
    expect(new Set(ids).size).toBe(8);
    expect((second.sessions[0]?.date ?? "") <= (first.sessions[3]?.date ?? "")).toBe(true);
  });

  it("one exercise's sets, each with its e1RM", async () => {
    const [session] = (await sessions({ exercise_id: "back-squat", detail: "sets", limit: 1 })).sessions;
    expect(session?.exercises.map((entry) => entry.exercise.id)).toEqual(["back-squat"]);
    expect(session?.exercises[0]?.sets?.[0]).toMatchObject({ load_lb: 265, reps: 8 });
  });
});

describe("the other reads", () => {
  it("get_athlete: the lifter, their gym and this connection", async () => {
    const out = await read("get_athlete", plan.GetAthleteOutput);
    expect(out.headline).toMatch(/^Intermediate/);
    expect(out.gym.plates_lb).toEqual([45, 35, 25, 10, 5, 2.5]);
    expect(out.connection.name).toBe("Dev");
  });

  it("get_exercise_progress: weekly bests, records, no trend from two sessions, and a settling calibration", async () => {
    const out = await read("get_exercise_progress", training.GetExerciseProgressOutput, { exercise_id: "back-squat" });
    expect(out.e1rm_by_week).toEqual([
      { week_of: "2026-11-30", e1rm_lb: 349, best_set: "255 × 8 @ 7" },
      { week_of: "2026-12-07", e1rm_lb: 362, best_set: "265 × 8 @ 7" },
    ]);
    expect(out.trend).toBeNull();
    expect(out.records.map((row) => row.reps)).toEqual([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect(out.records[7]).toEqual({
      reps: 8,
      best: { load_lb: 265, reps: 8, date: "2026-12-08" },
      estimate_lb: 286,
      display: "265 × 8, 8 Dec; est. 286 now",
    });
    expect(out.headline).toBe("Back Squat est. max 362, a new best on 8 Dec. 2 workouts so far.");
    expect(out.calibration).toMatchObject({ state: "settling", source: "history", e1rm_lb: 352 });
    expect(out.calibration?.display).toBe(
      "Settling: est. max about 352 (330–374), from 2 workouts. Loads still move with each rated set.",
    );
  });

  it("get_readiness: today's band with the reasons", async () => {
    const out = await read("get_readiness", body.GetReadinessOutput);
    expect(out.headline).toMatch(/^Yellow today: HRV \d+% under baseline/);
  });

  it("get_program: where the lifter is and what each slot asks next", async () => {
    const out = await read("get_program", plan.GetProgramOutput);
    expect(out.position).toMatchObject({ week: 3, of: 12, next_session: { date: "2026-12-15", day_key: "lower-a" } });
    expect(out.days[0]?.slots[0]?.next?.display).toBe("215 × 6–8");
  });

  it("search_exercises: catalog matches the gym can load, with when each was last done", async () => {
    const out = await read("search_exercises", search.SearchExercisesOutput, { query: "leg press" });
    expect(out.results[0]).toMatchObject({ id: "leg-press", last_done: { date: "2026-12-11" } });
  });
});
