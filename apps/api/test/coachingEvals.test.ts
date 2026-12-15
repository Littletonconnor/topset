// What a coaching AI needs from the tools to answer well, from the coaching
// evals run against the "stalled" lifter: week 7 of a block in kilograms, with
// a stalled bench, a sore knee and a deload due. Each case names the ask it
// came from. Topset runs no model, so these hold the tool replies to what an
// excellent answer needs instead of grading a model's words.
import * as plan from "@topset/schema/mcp/readPlan.ts";
import * as summary from "@topset/schema/mcp/readSummary.ts";
import * as training from "@topset/schema/mcp/readTraining.ts";
import { ProposeProgramChangeOutput, ProposeProgramOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedStalled } from "../scripts/seeds/stalled.ts";
import { okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const lifter = { id: seededAthleteId(1), name: "Sam" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedStalled(database.deps, lifter);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const ai = () => mcpOverHttp(served.url, devToken(lifter.id));

async function currentProgram() {
  return okOf(await ai().call("get_program"), plan.GetProgramOutput);
}

describe("check-ins lead with what needs a decision", () => {
  it('"How was last week?" puts the stalled bench and the due deload in the headline', async () => {
    const week = okOf(
      await ai().call("get_training_summary", { period: "last_week" }),
      summary.GetTrainingSummaryOutput,
    );
    expect(week.headline).toBe(
      "Week 6: 4 of 4 sessions, 24 of 24 sets (100%). Barbell Bench Press stalled, Back Squat PR, Chest-Supported Dumbbell Row PR. A deload is due.",
    );
    expect(week.deload.due).toBe(true);
  });

  it("a week of PRs never pushes the stalled lift into more_lifts", async () => {
    const week = okOf(
      await ai().call("get_training_summary", { period: "last_week" }),
      summary.GetTrainingSummaryOutput,
    );
    expect(week.lifts[0]?.exercise.id).toBe("barbell-bench-press");
    expect(week.lifts[0]?.flags.stall).toBe(true);
  });

  it('"Why is my bench stuck?" sees chest in the per-muscle view the why_stuck prompt reads', async () => {
    const month = okOf(
      await ai().call("get_training_summary", { period: "last_28_days", volume_by: "muscle" }),
      summary.GetTrainingSummaryOutput,
    );
    const muscles = month.volume.map((row) => ("muscle" in row ? row.muscle : null));
    expect(muscles).toEqual(expect.arrayContaining(["chest", "quads", "hamstrings", "glutes", "triceps"]));
  });

  it("mid-week, the caveat says hard sets read low until the week ends", async () => {
    const week = okOf(await ai().call("get_training_summary"), summary.GetTrainingSummaryOutput);
    expect(week.caveats[0]).toContain("so hard sets read low until it ends");
  });
});

describe("a lifter in kilograms reads kilograms everywhere", () => {
  it('"What should I bench next?" gives the next target in kg, not pounds', async () => {
    const program = await currentProgram();
    const slots = program.days.flatMap((day) => day.slots);
    const bench = slots.find((slot) => slot.slot_key === "upper-a.1");
    expect(bench?.next?.display).toBe("97.5 × 6–8");
    expect(bench?.next?.because).toBe("Under 6 3 times at 97.5. Holding 97.5.");
  });

  it('"What did I do last week?" lists sets in kg, with no tonnage', async () => {
    const sessions = okOf(await ai().call("get_sessions", { period: "last_week" }), training.GetSessionsOutput);
    const lowerB = sessions.sessions[0];
    expect(lowerB?.display).toBe("Lower B · 23 min · 6 sets");
    expect(lowerB?.exercises.map((exercise) => exercise.display)).toEqual([
      "110 × 8, 8, 8 @ 7–8",
      "172.5 × 12, 12, 10 @ 7–8",
    ]);
    expect(JSON.stringify(sessions)).not.toMatch(/tonnage/i);
  });
});

describe("program changes say only what is true of the change", () => {
  it('"Spare my knee and swap the pulldown for pull-ups" never carries a load to another lift', async () => {
    const program = await currentProgram();
    const sent = okOf(
      await ai().call("propose_program_change", {
        program_id: program.program.id,
        base_version: program.program.version,
        title: "Box squats and pull-ups",
        changes: [
          { op: "swap_exercise", slot_key: "lower-a.1", exercise_id: "box-squat" },
          { op: "swap_exercise", slot_key: "upper-b.2", exercise_id: "pull-up" },
        ],
        ...write("Box squats stop at parallel to spare your knee"),
      }),
      ProposeProgramChangeOutput,
    );
    expect(sent.diff.items.map((item) => item.to)).toEqual([
      "Box Squat · 3 × 6–8 @ 7–9 · load by RPE",
      "Pull-Up · 3 × 8–12 @ 7–9 · BW",
    ]);
  });
});

describe("program writes say only what is true of the change", () => {
  it("a change lists only the warnings it makes new, not the program's old ones", async () => {
    const program = await currentProgram();
    const sent = okOf(
      await ai().call("propose_program_change", {
        program_id: program.program.id,
        base_version: program.program.version,
        title: "Upper B on Wednesday",
        changes: [{ op: "update_day", day_key: "upper-b", weekday: "wed" }],
        ...write("Upper B moves to Wednesday"),
      }),
      ProposeProgramChangeOutput,
    );
    expect(sent.warnings.filter((warning) => warning.includes("hard sets"))).toEqual([]);
    expect(sent.warnings).toContain("Upper B is on wed, which isn't one of your training days.");
  });

  it('"Build me a new block" says accepting ends the program running now', async () => {
    const sent = okOf(
      await ai().call("propose_program", {
        program: {
          name: "Upper/Lower Hypertrophy 2",
          goal: "muscle",
          weeks: 6,
          start_on: "2026-12-21",
          days: [
            {
              day_key: "full",
              name: "Full body",
              weekday: "mon",
              prescriptions: [
                { exercise_id: "leg-press", sets: 3, reps: { min: 8, max: 12 }, target: { kind: "rpe" } },
              ],
            },
          ],
        },
        ...write("Six weeks to build muscle while your knee settles"),
      }),
      ProposeProgramOutput,
    );
    expect(sent.message).toBe(
      "Sent to the app for review. Nothing changes until Sam accepts it; accepting starts it on 21 Dec and ends Upper/Lower Hypertrophy.",
    );
  });
});

describe("every tool explains its inputs", () => {
  it("each top-level input field carries a description the model reads", async () => {
    const tools = await ai().listTools();
    const bare = tools.flatMap((tool) => {
      const schema = tool.inputSchema as { properties?: Record<string, { description?: string }> };
      return Object.entries(schema.properties ?? {})
        .filter(([key, field]) => field.description === undefined && key !== "cursor")
        .map(([key]) => `${tool.name}.${key}`);
    });
    expect(bare).toEqual([]);
  });
});
