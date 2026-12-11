import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { ReportView } from "./figures.ts";
import { LINK_BLOCKED, renderReport } from "./render.ts";

function fixture(name: string): ReportView {
  return ReportView.parse(JSON.parse(readFileSync(new URL(`../fixtures/${name}.json`, import.meta.url), "utf8")));
}

const draw = (view: ReportView) => renderReport(view, "en-US").value;

describe("renderReport, weekly", () => {
  const weekly = fixture("weekly");
  const out = draw(weekly);

  it("leads with the title, then dates and program, and says who wrote it", () => {
    expect(out).toContain('<h1 class="title">Week 2 of 8</h1>');
    expect(out).toMatch(/Nov 23\s?–\s?29 · Upper\/Lower Hypertrophy/);
    expect(out).toContain('<span class="kind">Claude’s check-in</span>');
  });

  it("names each week's value on hover", () => {
    expect(out).toContain('data-tip="Week of Nov 23: 382 lb"');
    expect(out).toContain('data-tip="Wednesday, Nov 25: Take it steady"');
  });

  it("reads every chart's numbers in its accessible label", () => {
    expect(out).toContain("Back Squat, best e1RM by week, last 6 weeks: 360, 366, 370, 372, 376, 382 lb");
    expect(out).toContain("Hamstrings 6 hard sets, target 6 to 12, week 1 6, Low");
    expect(out).toContain("Wednesday, Nov 25 Take it steady");
  });

  it("says a status in words, never by colour alone", () => {
    expect(out).toContain('<span class="flag-word">Low</span>');
    expect(out).toContain("3 Take it steady");
    expect(out).toContain('<span class="chip chip-stall">Stall</span>');
  });

  it("offers the one button, opening the report in the app", () => {
    expect(out.match(/<button/g)).toHaveLength(1);
    expect(out).toContain('data-open="topset://reports/rpt_01JEBA7K3M9Q2X5V8C4N6R1T0H"');
    expect(out).toContain("Proposed change · version 4 → 5 · waiting for Connor");
  });

  it("says where to find the report when the chat will not open the app", () => {
    const blocked = renderReport(weekly, "en-US", true).value;
    expect(blocked).not.toContain("<button");
    expect(blocked).toContain(LINK_BLOCKED);
  });

  it("escapes text that came from outside", () => {
    const hostile = structuredClone(weekly);
    const [first] = hostile.figures.lifts;
    if (first !== undefined) {
      first.exercise.name = "<script>alert(1)</script>";
    }
    expect(draw(hostile)).not.toContain("<script>");
  });

  it("names a report that was only shown, with no button", () => {
    const shown = {
      ...weekly,
      status: "shown" as const,
      app_link: null,
      figures: { ...weekly.figures, proposal: null },
    };
    const text = draw(shown);
    expect(text).toContain("Claude’s check-in, shown here only and not saved");
    expect(text).not.toContain("<button");
  });
});

describe("renderReport, thin data", () => {
  const out = draw(fixture("first-week"));

  it("draws dots without a line under 3 sessions, and says why", () => {
    expect(out).toContain("Not enough sessions for a trend");
    expect(out).not.toContain("spark-line");
    expect(out).toContain("Best e1RM · this week");
  });

  it("hides recovery and keeps the server's reason in the footer", () => {
    expect(out).not.toContain(">Recovery<");
    expect(out).toContain("Recovery is hidden: Topset has 9 days of readiness data and needs 14.");
  });
});

describe("renderReport, block", () => {
  const out = draw(fixture("block"));

  it("draws strength change on one axis, with lifts added or dropped mid-block named", () => {
    expect(out).toContain("e1RM change, week 1 → 8");
    expect(out).toContain("190 → 205 · from wk 4");
    expect(out).toContain("88 → 88 · wks 1–3");
    expect(out).toContain('class="st-zero"');
  });

  it("labels the missed session and the deload on their weeks", () => {
    expect(out).toContain("Week 5: 43 of 57 sets, 1 missed");
    expect(out).toContain("Week 6: 46 of 46 sets, Deload");
  });

  it("draws a readiness grid of every day in the block", () => {
    expect(out.match(/class="rd-cell /g)).toHaveLength(56);
    expect(out).toContain("41 Recovered");
    expect(out).toContain("2 Go lighter");
  });
});
