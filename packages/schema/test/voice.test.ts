// Words an AI reads: loads in the generated contracts are stored and sent in
// pounds (`_lb`). The lifter's display unit is the one `units` setting, so the
// bare code "kg" may appear as that value; no description or field names a
// metric load. The MCP tool list and the OpenAPI document are what AI clients
// and the app see, so the check reads those.
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const METRIC_WEIGHT = /\b(kg|kgs|kilos?|kilograms?)\b/i;

/** Every string inside a JSON value, with the path that leads to it. */
function strings(value: unknown, path = "$"): { path: string; text: string }[] {
  if (typeof value === "string") {
    return [{ path, text: value }];
  }
  if (Array.isArray(value)) {
    return value.flatMap((item, index) => strings(item, `${path}[${index}]`));
  }
  if (typeof value === "object" && value !== null) {
    const keys = Object.keys(value).flatMap((key) => strings(key, `${path}.<key>`));
    return [...keys, ...Object.entries(value).flatMap(([key, item]) => strings(item, `${path}.${key}`))];
  }
  return [];
}

function metricWords(file: string): string[] {
  const json: unknown = JSON.parse(readFileSync(new URL(`../${file}`, import.meta.url), "utf8"));
  return strings(json)
    .filter(({ text }) => text !== "kg" && METRIC_WEIGHT.test(text))
    .map(({ path, text }) => `${path}: ${text}`);
}

describe("generated contracts send loads in pounds", () => {
  test.each(["mcp-tools.json", "openapi.json"])("%s names no metric weight", (file) => {
    expect(metricWords(file), "Send loads in pounds (`_lb`). Only the units setting names kg.").toEqual([]);
  });

  test("the pattern catches the spellings it is for, and nothing else", () => {
    expect(["80 kg", "in KG", "kilograms", "kilo"].every((text) => METRIC_WEIGHT.test(text))).toBe(true);
    expect(["skg", "backgrounds", "load_lb"].some((text) => METRIC_WEIGHT.test(text))).toBe(false);
  });
});
