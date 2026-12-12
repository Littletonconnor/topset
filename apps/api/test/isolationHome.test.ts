// One athlete can never read or change another's Home: layout, goals,
// insights, events or suppressions. Ana and Ben use the same row ids, so a
// write keyed only by id would land on the wrong lifter.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { InsightID, LifterGoalID } from "@topset/schema/ids.ts";
import { InsightWriteOutput } from "@topset/schema/mcp/writeHome.ts";
import { userCaller } from "../src/services/caller.ts";
import { getHomeLayout, listGoals, putGoal, putHomeLayout } from "../src/services/homeLayout.ts";
import { recordInsightEvent } from "../src/services/insightEvents.ts";
import { activeSuppressions, liveInsights } from "../src/services/insightRows.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { mcpAs } from "./mcpClient.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;
const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));
const GOAL = LifterGoalID.parse("gol_01JQ0000000000000000000001");

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

afterAll(async () => {
  await database.drop();
});

describe("Home", () => {
  it("keeps each lifter's layout and goals apart, even with the same goal id", async () => {
    const { deps } = database;
    await putHomeLayout(deps, ana, {
      items: [{ kind: "ai_stack", id: "ai", size: "large" }],
      edited_at: null,
      cadences: ["weekly"],
    });
    expect(await getHomeLayout(deps, ben)).toBeNull();
    const goal = {
      id: GOAL,
      target: { kind: "bodyweight" as const, load_lb: 180 },
      by: null,
      status: "active" as const,
      reached_at: null,
    };
    await putGoal(deps, ana, goal);
    await putGoal(deps, ben, { ...goal, target: { kind: "bodyweight", load_lb: 200 } });
    expect((await listGoals(deps, ana)).map((item) => item.target.load_lb)).toEqual([180]);
    expect((await listGoals(deps, ben)).map((item) => item.target.load_lb)).toEqual([200]);
  });

  it("never shows or lets another lifter act on an insight", async () => {
    const { deps } = database;
    const ai = mcpAs(deps, await connectAi(deps, ana.athleteId));
    const posted = okOf(
      await ai.call("publish_insight", {
        template: "observation",
        topic: { kind: "consistency", id: "mornings" },
        lifecycle: { kind: "persistent" },
        headline: "You train most often early in the week",
        ...write("Pattern in training days"),
      }),
      InsightWriteOutput,
    );
    expect(await liveInsights(deps, ben)).toEqual([]);
    const event = { id: "evt-1", kind: "dismissed" as const, answer: null, at: "2026-12-15T19:00:00.000Z" };
    const refused = await recordInsightEvent(deps, ben, { insightId: InsightID.parse(posted.insight_id), event });
    expect(refused?.error.code).toBe("not_found");
    expect(await activeSuppressions(deps, ana)).toEqual([]);
    expect((await liveInsights(deps, ana)).map((row) => row.id)).toEqual([posted.insight_id]);
  });
});
