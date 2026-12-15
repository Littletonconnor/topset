import { describe, expect, test } from "vitest";
import { readSweepLog } from "./sweepLog.ts";

const JPEG = Buffer.from([255, 216, 255, 224, 1, 2, 3, 255, 217]);
const base64 = JPEG.toString("base64");

function stamped(lines: string[]): string {
  return lines.map((line) => `2026-12-15T09:41:02.1234567Z ${line}`).join("\n");
}

describe("readSweepLog", () => {
  test("decodes each screenshot, even when its base64 is wrapped", () => {
    const log = stamped([
      "ios: shot-begin home-dark-largest",
      base64.slice(0, 5),
      base64.slice(5),
      "ios: shot-end home-dark-largest",
    ]);
    const { shots } = readSweepLog(log);
    expect(shots.map((shot) => shot.name)).toEqual(["home-dark-largest"]);
    expect(shots[0]?.jpeg.equals(JPEG)).toBe(true);
  });

  test("reads a line that starts a new log chunk with a byte-order mark", () => {
    const log = stamped([
      "ios: shot-begin home-light-default",
      base64.slice(0, 5),
      base64.slice(5),
      "ios: shot-end home-light-default",
    ]);
    const lines = log.split("\n");
    lines[2] = `\uFEFF${lines[2] ?? ""}`;
    expect(readSweepLog(lines.join("\n")).shots[0]?.jpeg.equals(JPEG)).toBe(true);
  });

  test("keeps each audit's issues and the other ios lines", () => {
    const log = stamped([
      "ios: app and UI tests built, 412s in",
      "ios: audit-begin you-light-default",
      '- contrast: "Send feedback"',
      "",
      "ios: audit-end you-light-default",
      "ios: 152 screenshots in build/sweep",
    ]);
    expect(readSweepLog(log)).toEqual({
      shots: [],
      audits: [{ name: "you-light-default", issues: ['- contrast: "Send feedback"'] }],
      notes: ["app and UI tests built, 412s in", "152 screenshots in build/sweep"],
    });
  });

  test("drops a block the log cut off before its end marker", () => {
    const log = stamped(["ios: shot-begin home-light-default", base64]);
    expect(readSweepLog(log).shots).toEqual([]);
  });
});
