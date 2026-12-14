import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { ProgramVersion } from "@topset/schema/program.ts";
import { applyChange } from "./programChange.ts";

const fixture = new URL(
  "../../../../packages/schema/fixtures/valid/ProgramVersion/upper-lower-v4.json",
  import.meta.url,
);
const version = ProgramVersion.parse(JSON.parse(readFileSync(fixture, "utf8")));
const apply = (from: ProgramVersion, changes: Parameters<typeof applyChange>[1]["changes"]) =>
  applyChange(from, { changes, effectiveFromWeek: 2, currentWeek: 1 });

function onAnyDays(): ProgramVersion {
  const copy = structuredClone(version);
  copy.schedule = "any_days";
  for (const day of copy.days) {
    day.weekday = null;
  }
  return copy;
}

describe("set_schedule", () => {
  test("any days clears every weekday and shows the switch on the review card", () => {
    const applied = apply(version, [{ op: "set_schedule", schedule: "any_days" }]);
    if ("error" in applied) {
      throw new Error(applied.error.message);
    }
    expect(applied.plan.schedule).toBe("any_days");
    expect(applied.plan.days.map((day) => day.weekday)).toEqual(version.days.map(() => null));
    expect(applied.diff.items).toContainEqual(
      expect.objectContaining({
        kind: "schedule_changed",
        from: "Set days",
        to: `Any days · ${version.days.length} a week`,
      }),
    );
  });

  test("a weekday sent to a program on any days doesn't stick", () => {
    const anyDays = onAnyDays();
    const day = anyDays.days[0]?.day_key ?? "";
    const applied = apply(anyDays, [{ op: "update_day", day_key: day, weekday: "mon" }]);
    expect("error" in applied ? null : applied.plan.days[0]?.weekday).toBeNull();
  });

  test("back to set days needs a weekday for every day", () => {
    const anyDays = onAnyDays();
    const failed = apply(anyDays, [{ op: "set_schedule", schedule: "set_days" }]);
    expect("error" in failed ? failed.error.code : null).toBe("invalid_input");
    const fixed = apply(anyDays, [
      { op: "set_schedule", schedule: "set_days" },
      ...anyDays.days.map((d) => ({ op: "update_day" as const, day_key: d.day_key, weekday: "fri" as const })),
    ]);
    expect("error" in fixed ? null : fixed.plan.schedule).toBe("set_days");
  });
});
