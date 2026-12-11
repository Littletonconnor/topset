// Words an AI reads: every description and string in the generated contracts
// is pounds only. The MCP tool list and the OpenAPI document
// are what AI clients and the app see, so the check reads those.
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
    .filter(({ text }) => METRIC_WEIGHT.test(text))
    .map(({ path, text }) => `${path}: ${text}`);
}

describe("generated contracts are pounds only", () => {
  test.each(["mcp-tools.json", "openapi.json"])("%s names no metric weight", (file) => {
    expect(metricWords(file), "Write loads in pounds (`_lb`, lb). Topset has no kg.").toEqual([]);
  });

  test("the pattern catches the spellings it is for, and nothing else", () => {
    expect(["80 kg", "in KG", "kilograms", "kilo"].every((text) => METRIC_WEIGHT.test(text))).toBe(true);
    expect(["skg", "backgrounds", "load_lb"].some((text) => METRIC_WEIGHT.test(text))).toBe(false);
  });
});
