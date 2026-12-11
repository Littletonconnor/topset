// The fixtures are save_report results: they must satisfy the contract in
// packages/schema and the shape this app draws. The built file must fit its
// budget and load nothing from another origin (RFC 0013).
import { readFileSync, readdirSync } from "node:fs";
import { gzipSync } from "node:zlib";
import { SaveReportOutput } from "@topset/schema/mcp/write-log.ts";
import { describe, expect, it } from "vitest";
import { ReportView } from "../src/figures.ts";

const dir = new URL("../fixtures/", import.meta.url);
const names = readdirSync(dir).filter((name) => name.endsWith(".json"));
const html = readFileSync(new URL("../report.html", import.meta.url), "utf8");

describe.each(names)("fixtures/%s", (name) => {
  const data: unknown = JSON.parse(readFileSync(new URL(name, dir), "utf8"));

  it("is a valid save_report result", () => {
    expect(SaveReportOutput.safeParse(data).error).toBeUndefined();
  });

  it("is a report this app can draw", () => {
    expect(ReportView.safeParse(data).error).toBeUndefined();
  });
});

describe("report.html", () => {
  it("stays under 20 KB gzipped", () => {
    expect(gzipSync(html).length).toBeLessThanOrEqual(20_000);
  });

  it("is one document: no external scripts, styles, fonts or images", () => {
    expect(html).not.toMatch(/<(script|link|img)[^>]+(src|href)=/i);
    expect(html).not.toMatch(/url\(\s*["']?https?:/i);
    expect(html).not.toMatch(/@import/);
  });
});
