// Home's insights end to end: an AI posts through MCP, limits hold across every connection, every number is
// Topset's, reports keep the weekly check-in current, and nothing an AI does moves the lifter's layout.
import { GetHomeContextOutput, InsightWriteOutput } from "@topset/schema/mcp/writeHome.ts";
import { InsightList } from "@topset/schema/insight.ts";
import { LifterGoalList } from "@topset/schema/lifterGoal.ts";
import { SaveReportOutput } from "@topset/schema/mcp/writeLog.ts";
import { describe, expect, it } from "vitest";
import { eq } from "drizzle-orm";
import { homeLayouts } from "../src/db/home.ts";
import { errorOf, okOf, write } from "./aiConnection.ts";
import { ana, as, lifter, sam, trend, url, useHomeWorld, world } from "./homeWorld.ts";

useHomeWorld();

describe("publishing", () => {
  it("resolves figures, picks the kind and writes the action's label", async () => {
    const posted = okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput);
    expect(posted.kind).toBe("your_numbers");
    expect(posted.figures[0]?.label).toMatch(/^Est. max · /);
    const listed = InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter() })).json());
    expect(listed.insights.map((item) => item.id)).toContain(posted.insight_id);
    expect(listed.insights[0]?.action?.label).toMatch(/^Open /);
  });

  it("refuses a number that isn't in the figures", async () => {
    const error = errorOf(
      await (await as()).call("publish_insight", trend({ headline: "Squat is up 999 lb this block" })),
      "unsupported_number",
    );
    expect(error.details).toMatchObject({ numbers: ["999"] });
  });

  it("refuses a recommendation without a pending proposal of its own", async () => {
    const error = errorOf(
      await (await as()).call("publish_insight", trend({ template: "recommendation" })),
      "invalid_input",
    );
    expect(error.code).toBe("invalid_input");
  });

  it("holds three findings across every AI, then says the stack is full", async () => {
    const posts = await Promise.all(
      ["a", "b", "c"].map(async (id) =>
        (await as()).call("publish_insight", trend({ topic: { kind: "exercise", id } })),
      ),
    );
    expect(posts.map((post) => okOf(post, InsightWriteOutput).kind)).toEqual([
      "your_numbers",
      "your_numbers",
      "your_numbers",
    ]);
    const error = errorOf(
      await (await as()).call("publish_insight", trend({ topic: { kind: "exercise", id: "d" } })),
      "stack_full",
    );
    expect(Object.keys(error.details ?? {})).toContain("active");
  });

  it("never touches the lifter's layout", async () => {
    const layout = { items: [{ kind: "ai_stack", id: "ai", size: "medium" }], edited_at: null, cadences: ["weekly"] };
    await fetch(url("/v1/home/layout"), { method: "PUT", headers: lifter(), body: JSON.stringify(layout) });
    const [before] = await world().database.deps.db.select().from(homeLayouts).where(eq(homeLayouts.athleteId, sam));
    okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput);
    const [after] = await world().database.deps.db.select().from(homeLayouts).where(eq(homeLayouts.athleteId, sam));
    expect(after).toEqual(before);
  });
});

const report = () => ({
  kind: "weekly",
  period: "last_week",
  headline: "Week 2 done in full, every lift up",
  lifts: [{ exercise_id: "back-squat", comment: "Moved up again at the same effort." }],
  next: "Same plan this week.",
  ...write("Weekly check-in"),
});

describe("saving a weekly report", () => {
  it("updates the weekly check-in on Home, linking the report", async () => {
    const saved = okOf(await (await as()).call("save_report", report()), SaveReportOutput);
    expect(saved.home_updated).toBe(true);
    const listed = InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter() })).json());
    const card = listed.insights.find((item) => item.template === "check_in");
    expect(card?.action).toMatchObject({ kind: "read_report", report_id: saved.report.id, label: "Read check-in" });
  });

  it("leaves Home alone without home:write, and still saves the report", async () => {
    const reader = await as(sam, { scopes: ["training:read", "notes:write"] });
    const saved = okOf(await reader.call("save_report", report()), SaveReportOutput);
    expect(saved.home_updated).toBe(false);
    expect(saved.note_id).not.toBeNull();
  });
});

const strength = (ids?: string[]) => ({ type: "strength", exercise_id: null, goal_id: null, exercise_ids: ids });

describe("reading Home", () => {
  it("names the lifts the lifter chose for the Est. max card, and none when Topset picks", async () => {
    const layout = {
      items: [
        { kind: "widget", id: "s1", size: "medium", widget: strength(["deadlift", "back-squat"]) },
        { kind: "widget", id: "s2", size: "medium", widget: strength() },
      ],
      edited_at: "2026-12-16T18:00:00.000Z",
      cadences: ["weekly"],
    };
    await fetch(url("/v1/home/layout"), { method: "PUT", headers: lifter(), body: JSON.stringify(layout) });
    const context = okOf(await (await as()).call("get_home_context", {}), GetHomeContextOutput);
    expect(context.widgets.map((item) => item.exercises.map((lift) => lift.id))).toEqual([
      ["deadlift", "back-squat"],
      [],
    ]);
    expect(context.widgets.map((item) => item.exercise?.id ?? null)).toEqual(["deadlift", null]);
  });
});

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
    const context = okOf(await (await as()).call("get_home_context", {}), GetHomeContextOutput);
    expect(context.goals.map((item) => item.display)).toEqual(["Back Squat 260 × 5"]);
  });
});

describe("scope and isolation", () => {
  it("a connection without home:write reads Home but cannot post", async () => {
    const reader = await as(sam, { scopes: ["training:read"] });
    const context = okOf(await reader.call("get_home_context", {}), GetHomeContextOutput);
    expect(context.can_post).toBe(false);
    errorOf(await reader.call("publish_insight", trend()), "scope_missing");
  });

  it("another lifter never sees these insights", async () => {
    okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput);
    const listed = InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter(ana) })).json());
    expect(listed.insights).toEqual([]);
  });
});
