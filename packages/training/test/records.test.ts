import { describe, expect, test } from "vitest";
import { repRecords } from "../src/records.ts";
import type { RecordSession, RepRecord } from "../src/records.ts";
import { fixture } from "./loadFixture.ts";

interface C {
  name: string;
  e1rm_lb: number | null;
  sessions: RecordSession<string>[];
  expected: RepRecord<string>[];
}

describe("records.json", () => {
  test.each((fixture("records") as { cases: C[] }).cases)("$name", (c) => {
    expect(repRecords(c.sessions, c.e1rm_lb)).toEqual(c.expected);
  });
});

describe("repRecords", () => {
  test("skips sets with no load or no reps", () => {
    const rows = repRecords(
      [
        {
          day: "2026-12-01",
          sets: [
            { load_lb: 0, reps: 5 },
            { load_lb: 100, reps: 0 },
          ],
        },
      ],
      null,
    );
    expect(rows.every((row) => row.best === null)).toBe(true);
  });
});
