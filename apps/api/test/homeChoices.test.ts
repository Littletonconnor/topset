// The lifter's choices on Home bind every AI: a dismissal or an early lift reaches all connections, and an
// answer reaches the asking AI once, as feedback.
import { GetHomeContextOutput, InsightWriteOutput } from "@topset/schema/mcp/writeHome.ts";
import { InsightList } from "@topset/schema/insight.ts";
import { describe, expect, it } from "vitest";
import { errorOf, okOf, write } from "./aiConnection.ts";
import { as, lifter, sendEvent, trend, url, useHomeWorld } from "./homeWorld.ts";

useHomeWorld();

describe("the lifter's choices bind every AI", () => {
  it("a dismissal blocks the topic for every template and every connection", async () => {
    const posted = okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput);
    const sent = await sendEvent(posted.insight_id, { kind: "dismissed" });
    expect(sent.status).toBe(204);
    const other = await as();
    errorOf(
      await other.call("publish_insight", trend({ template: "observation", figures: [], action: undefined })),
      "suppressed",
    );
    const context = okOf(await other.call("get_home_context", {}), GetHomeContextOutput);
    expect(context.suppressions.map((rule) => rule.rule)).toContain("topic");
  });

  it("lifting a suppression early lets the topic back", async () => {
    const posted = okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput);
    await sendEvent(posted.insight_id, { kind: "dismissed" });
    const listed = InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter() })).json());
    await Promise.all(
      listed.suppressions.map((rule) =>
        fetch(url(`/v1/suppressions/${rule.id}`), { method: "DELETE", headers: lifter() }),
      ),
    );
    expect(okOf(await (await as()).call("publish_insight", trend()), InsightWriteOutput).kind).toBe("your_numbers");
  });

  it("an answer reaches the asking AI as feedback, once", async () => {
    const ai = await as();
    const question = {
      template: "question",
      topic: { kind: "exercise", id: "bench-press" },
      lifecycle: { kind: "persistent" },
      headline: "How did your shoulder feel on bench?",
      answers: ["Better", "Same", "Worse"],
      ...write("Shoulder check"),
    };
    const posted = okOf(await ai.call("publish_insight", question), InsightWriteOutput);
    okOf(await ai.call("get_home_context", {}), GetHomeContextOutput);
    await sendEvent(posted.insight_id, { kind: "answered", answer: "Better" });
    const first = okOf(await ai.call("get_home_context", {}), GetHomeContextOutput);
    expect(first.feedback).toMatchObject([{ insight_id: posted.insight_id, kind: "answered", answer: "Better" }]);
    const again = okOf(await ai.call("get_home_context", {}), GetHomeContextOutput);
    expect(again.feedback).toEqual([]);
  });
});

describe("the AI stack's limit under load", () => {
  it("holds three findings when several AIs post at the same moment", async () => {
    const ais = await Promise.all(["a", "b", "c", "d", "e"].map(async () => as()));
    const posts = await Promise.all(
      ais.map(async (ai, index) =>
        ai.call("publish_insight", trend({ topic: { kind: "exercise", id: `lift-${index}` } })),
      ),
    );
    const shown = posts.filter((post) => post.isError !== true);
    expect(shown).toHaveLength(3);
    const listed = InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter() })).json());
    expect(listed.insights.filter((item) => !item.pinned)).toHaveLength(3);
  });
});
