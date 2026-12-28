// The lifter's goals reach their AI in get_athlete, and AIs have no tool that posts to Today.
import { LifterGoalList } from "@topset/schema/lifterGoal.ts";
import { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import { describe, expect, it } from "vitest";
import { okOf } from "./aiConnection.ts";
import { as, lifter, url, useHomeWorld } from "./homeWorld.ts";

useHomeWorld();

describe("goals", () => {
  it("keeps a block's goal as a set and shows it to the AI as one", async () => {
    const goal = {
      id: "gol_01JQ0000000000000000000002",
      target: {
        kind: "lift_set",
        exercise_id: "back-squat",
        load_lb: 260,
        reps: 5,
        program_id: "prg_01JQ0000000000000000000001",
      },
      by: "2027-01-03",
      status: "active",
      reached_at: null,
    };
    const put = await fetch(url(`/v1/goals/${goal.id}`), {
      method: "PUT",
      headers: lifter(),
      body: JSON.stringify(goal),
    });
    expect(put.status).toBe(204);
    const listed = LifterGoalList.parse(await (await fetch(url("/v1/goals"), { headers: lifter() })).json());
    expect(listed.goals.map((item) => item.target)).toEqual([goal.target]);
    const { goals } = okOf(await (await as()).call("get_athlete", {}), GetAthleteOutput);
    expect(goals.map((item) => item.display)).toEqual(["Back Squat 260 × 5"]);
  });
});

it("asks for no scope that posts to Today", () => {
  expect(TOOLS.filter((tool) => tool.scope === "home:write")).toEqual([]);
});
