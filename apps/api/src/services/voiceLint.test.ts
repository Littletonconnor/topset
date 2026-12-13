import { describe, expect, it } from "vitest";
import { useDisplayUnit } from "@topset/training/units.ts";
import { lintFields, lintText } from "./voiceLint.ts";

const rules = (text: string) => lintText("reason", text).map((span) => span.rule);

describe("lintText", () => {
  it("passes plain words in the house notation", () => {
    expect(lintText("reason", "Bench 225 × 5 @ 8 two weeks running; drop to RPE 7–8.")).toEqual([]);
  });

  it("flags kilograms, hype, emoji, exclamation marks and the word difficulty", () => {
    expect(rules("Crushed 100 kg! 💪 Lower the difficulty")).toEqual([
      "hype",
      "lifter_unit",
      "exclamation",
      "emoji",
      "difficulty",
    ]);
  });

  it("flags pounds for a lifter in kilograms, and passes kilograms", () => {
    useDisplayUnit(() => "kg");
    try {
      expect(rules("Hold 100 kg; 220 lb was too heavy")).toEqual(["lifter_unit"]);
    } finally {
      useDisplayUnit(() => "lb");
    }
  });

  it("flags RPE other than a whole number from 6 to 10, in either spelling", () => {
    expect(rules("RPE 11 then @ 7.3")).toEqual(["rpe_range", "rpe_range"]);
    expect(rules("RPE 7–9, then @ 10")).toEqual([]);
    expect(rules("@ 8.5")).toEqual(["rpe_range"]);
  });

  it("flags week shorthand and talk about the app instead of the training", () => {
    expect(rules("Squat anchored to Topset, deload wk 8, 4 wks")).toEqual(["app_name", "shorthand", "shorthand"]);
    expect(rules("Deload in week 8. Squat starts from your last sets.")).toEqual([]);
  });

  it("points at the exact words", () => {
    const [span] = lintText("note", "Felt epic today");
    expect(span).toMatchObject({ field: "note", start: 5, end: 9, text: "epic" });
  });
});

describe("lintFields", () => {
  it("returns lint_failed with every span, or null when the words are clean", () => {
    expect(lintFields({ reason: "Missed reps at 185", note: undefined })).toBeNull();
    const failed = lintFields({ reason: "Awesome week", title: "Up 5 kg" });
    expect(failed?.error.code).toBe("lint_failed");
    expect(failed?.error.details?.spans).toHaveLength(2);
  });
});
