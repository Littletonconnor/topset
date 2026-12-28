// What the lifter does with a finding an AI once posted, from an app build that still shows them.
import { InsightList } from "@topset/schema/insight.ts";
import { describe, expect, it } from "vitest";
import { ana, finding, lifter, sendEvent, url, useHomeWorld, world } from "./homeWorld.ts";

useHomeWorld();

const listed = async (athlete?: typeof ana) =>
  InsightList.parse(await (await fetch(url("/v1/insights"), { headers: lifter(athlete) })).json());

describe("findings posted before the tools for them went", () => {
  it("still reach the phone of the lifter they are about, and nobody else's", async () => {
    const id = await finding(world().database);
    expect((await listed()).insights.map((item) => item.id)).toEqual([id]);
    expect((await listed(ana)).insights).toEqual([]);
  });

  it("go once dismissed, and lifting what that blocks works", async () => {
    const id = await finding(world().database);
    expect((await sendEvent(id, { kind: "dismissed" })).status).toBe(204);
    const { insights, suppressions } = await listed();
    expect(insights).toEqual([]);
    expect(suppressions.map((rule) => rule.rule)).toEqual(["topic"]);
    await Promise.all(
      suppressions.map((rule) => fetch(url(`/v1/suppressions/${rule.id}`), { method: "DELETE", headers: lifter() })),
    );
    expect((await listed()).suppressions).toEqual([]);
  });
});
