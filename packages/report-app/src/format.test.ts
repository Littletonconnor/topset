import { describe, expect, it } from "vitest";
import { dateRange, longDay, sets, signed, weekdayInitial, wholeLb } from "./format.ts";

describe("format", () => {
  it("writes whole pounds with grouping", () => {
    expect(wholeLb(1240.4, "en-US")).toBe("1,240");
  });

  it("signs changes with a true minus, and = for none", () => {
    expect(signed(6, "en-US")).toBe("+6");
    expect(signed(-9, "en-US")).toBe("−9");
    expect(signed(0.4, "en-US")).toBe("=");
  });

  it("keeps half hard sets", () => {
    expect(sets(12.5, "en-US")).toBe("12.5");
    expect(sets(12, "en-US")).toBe("12");
  });

  it("formats a week in the chat's locale and shows the year only across years", () => {
    expect(dateRange("2026-11-23", "2026-11-29", "en-US")).toMatch(/^Nov 23\s?–\s?29$/);
    expect(dateRange("2026-11-23", "2026-11-29", "en-GB")).toMatch(/^23\s?–\s?29 Nov$/);
    expect(dateRange("2026-11-16", "2027-01-10", "en-US")).toContain("2027");
  });

  it("names days without shifting them across time zones", () => {
    expect(weekdayInitial("2026-11-23", "en-US")).toBe("M");
    expect(longDay("2026-11-29", "en-US")).toBe("Sunday, Nov 29");
  });
});
