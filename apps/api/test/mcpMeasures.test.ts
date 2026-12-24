// Holds and cardio over MCP: a workout logged away from the app with a plank
// and a rower piece reads back in time and distance, and get_exercise_progress
// charts each by its own best instead of an e1RM.
import * as training from "@topset/schema/mcp/readTraining.ts";
import * as log from "@topset/schema/mcp/writeLog.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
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

describe("holds and cardio", () => {
  it("logs a plank and a rower piece, and charts each by its best", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const session = {
      date: "2026-12-12",
      name: "Conditioning",
      exercises: [
        { exercise_id: "plank", sets: [{ duration_s: 45 }, { duration_s: 62 }] },
        { exercise_id: "rowing-machine", sets: [{ duration_s: 118, distance_m: 500 }] },
      ],
    };
    okOf(await mcp.call("log_session", { ...session, ...write() }), log.LogSessionOutput);
    const plank = okOf(
      await mcp.call("get_exercise_progress", { exercise_id: "plank" }),
      training.GetExerciseProgressOutput,
    );
    expect(plank.measure).toEqual({
      kind: "longest_hold",
      title: "Longest hold",
      best: { value: 62, date: "2026-12-12", display: "1:02" },
      by_session: [{ value: 62, date: "2026-12-12", display: "1:02" }],
    });
    expect(plank.headline).toBe("Plank longest hold 1:02 on 12 Dec. 1 workout so far.");
    const rower = okOf(
      await mcp.call("get_exercise_progress", { exercise_id: "rowing-machine" }),
      training.GetExerciseProgressOutput,
    );
    expect(rower.measure?.best?.display).toBe("500 m");
    const squat = okOf(
      await mcp.call("get_exercise_progress", { exercise_id: "back-squat" }),
      training.GetExerciseProgressOutput,
    );
    expect(squat.measure).toBeNull();
  });
});

describe("heart rate and effort on cardio an AI logs", () => {
  it("keeps a ride's heart rate and effort, and logs a class on time alone", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const session = {
      date: "2026-12-11",
      name: "Bike",
      exercises: [
        {
          exercise_id: "stationary-bike",
          sets: [{ duration_s: 2415, distance_m: 14_484 }],
          cardio: { avg_bpm: 144, max_bpm: 163, effort: "moderate" },
        },
        { exercise_id: "spin-bike", sets: [{ duration_s: 2700 }] },
      ],
    };
    okOf(await mcp.call("log_session", { ...session, ...write() }), log.LogSessionOutput);
    const read = okOf(
      await mcp.call("get_sessions", {
        exercise_id: "stationary-bike",
        period: { from: "2026-12-11", to: "2026-12-11" },
      }),
      training.GetSessionsOutput,
    );
    expect(read.sessions[0]?.exercises[0]?.run).toMatchObject({ avg_bpm: 144, max_bpm: 163, effort: "moderate" });
  });

  it("refuses heart rate on a lift, an average above the max, and a run with no distance", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const bench = { exercise_id: "barbell-bench-press", sets: [{ load_lb: 135, reps: 5 }], cardio: { avg_bpm: 120 } };
    const swapped = { exercise_id: "spin-bike", sets: [{ duration_s: 60 }], cardio: { avg_bpm: 170, max_bpm: 120 } };
    const run = { exercise_id: "outdoor-run", sets: [{ duration_s: 1800 }] };
    const refused = async (entry: object) =>
      errorOf(await mcp.call("log_session", { date: "2026-12-11", exercises: [entry], ...write() }), "invalid_input");
    expect((await refused(bench)).message).toContain("only for a run, ride, class");
    await refused(swapped);
    expect((await refused(run)).message).toContain("distance_m");
  });
});
