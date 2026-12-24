import { describe, expect, test } from "vitest";
import type { InsightFigure } from "@topset/schema/insightParts.ts";
import { checkInsightText, unsupportedNumbers } from "./insightChecks.ts";

const squat: InsightFigure = {
  metric: "e1rm",
  label: "Est. max · Squat",
  period: { label: "This program", from: "2026-11-02", to: "2026-12-20" },
  value: 282,
  display: "282 lb",
  prior: { value: 264, display: "264 lb" },
  detail: "Top set 245 × 5 @ 8",
  change_display: "+18 lb",
  series: [
    { date: "2026-11-02", value: 264 },
    { date: "2026-12-14", value: 282 },
  ],
};

describe("the number check", () => {
  test("passes numbers that are in the figures", () => {
    expect(unsupportedNumbers({ headline: "Squat is up 18 lb in 7 weeks, to 282 lb" }, [squat])).toEqual([]);
  });

  test("passes the house notation of a figure's top set", () => {
    expect(unsupportedNumbers({ headline: "Top set 245 × 5 @ 8 moved well" }, [squat])).toEqual([]);
  });

  test("names a load the figures don't hold", () => {
    expect(unsupportedNumbers({ headline: "Squat is up 30 lb" }, [squat])).toEqual([{ field: "headline", text: "30" }]);
  });

  test("checks reps and RPE in house notation", () => {
    const found = unsupportedNumbers({ body: "Try 250 × 3 @ 9 next" }, [squat]).map((item) => item.text);
    expect(found).toEqual(expect.arrayContaining(["250", "3", "9"]));
  });

  test("leaves bare words like Week 3 alone", () => {
    expect(unsupportedNumbers({ headline: "Week 3 went to plan" }, [squat])).toEqual([]);
  });

  test("fails with unsupported_number and lists the numbers", () => {
    const refused = checkInsightText({ headline: "Squat is up 30 lb", body: null }, [squat]);
    expect(refused?.error.code).toBe("unsupported_number");
    expect(refused?.error.details).toMatchObject({ numbers: ["30"] });
  });

  test("a question with no figures may quote no quantity", () => {
    expect(checkInsightText({ headline: "How did your shoulder feel on bench?", body: null }, [])).toBeNull();
    expect(checkInsightText({ headline: "Did 5 sets of bench feel heavy?", body: null }, [])?.error.code).toBe(
      "unsupported_number",
    );
  });
});
