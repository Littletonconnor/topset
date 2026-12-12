import { mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { createLogger } from "./log.ts";

const now = () => new Date("2026-12-11T05:00:00.000Z");

describe("createLogger", () => {
  it("writes one JSON object per line to stdout and the file", () => {
    const lines: string[] = [];
    const file = join(mkdtempSync(join(tmpdir(), "topset-log-")), "nested", "api.log");
    createLogger({
      write: (line) => {
        lines.push(line);
      },
      file,
      now,
    }).log("info", "request", { status: 200 });
    const expected = '{"time":"2026-12-11T05:00:00.000Z","level":"info","msg":"request","status":200}\n';
    expect(lines).toEqual([expected]);
    expect(readFileSync(file, "utf8")).toBe(expected);
  });

  it("spells out an error's name and message", () => {
    const lines: string[] = [];
    createLogger({
      write: (line) => {
        lines.push(line);
      },
      now,
    }).log("error", "failed", { err: new TypeError("bad") });
    expect(lines[0]).toContain('"name":"TypeError","message":"bad"');
  });

  it("hands every line to the forward, fields as given", () => {
    const forwarded: unknown[] = [];
    const err = new Error("down");
    createLogger({
      write: () => undefined,
      now,
      forward: (level, msg, fields) => {
        forwarded.push({ level, msg, fields });
      },
    }).log("error", "unhandled", { route: "/v1/sessions/:id", err });
    expect(forwarded).toEqual([{ level: "error", msg: "unhandled", fields: { route: "/v1/sessions/:id", err } }]);
  });
});
