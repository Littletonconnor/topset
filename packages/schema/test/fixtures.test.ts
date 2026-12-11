// Runs every file under fixtures/. fixtures/valid/<name>/*.json must parse;
// fixtures/invalid/<name>/*.json hold {why, input} and must fail. <name> is a
// schema in NAMED_SCHEMAS, or tools/<tool>.input / tools/<tool>.output.
// fixtures/released/<app version>/<name>/*.json are the payloads a shipped app
// sends and reads; they are frozen and must keep parsing.
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";
import type { z } from "zod";
import { NAMED_SCHEMAS } from "../src/contract.ts";
import { TOOLS } from "../src/mcp/tools.ts";

const ROOT = new URL("../fixtures/", import.meta.url).pathname;

function schemaFor(name: string): z.ZodType {
  const toolMatch = /^tools\/([a-z_]+)\.(input|output)$/.exec(name);
  if (toolMatch !== null) {
    const tool = TOOLS.find((candidate) => candidate.name === toolMatch[1]);
    if (tool === undefined) {
      throw new Error(`No tool named ${toolMatch[1]} for fixtures/${name}`);
    }
    return toolMatch[2] === "input" ? tool.input : tool.output;
  }
  if (!(name in NAMED_SCHEMAS)) {
    throw new Error(`No schema named ${name} for fixtures/${name}`);
  }
  return NAMED_SCHEMAS[name as keyof typeof NAMED_SCHEMAS];
}

function fixtureFiles(kind: "valid" | "invalid" | "released"): { name: string; file: string }[] {
  if (!existsSync(join(ROOT, kind))) {
    return [];
  }
  return readdirSync(join(ROOT, kind), { recursive: true, encoding: "utf8" })
    .filter((path) => path.endsWith(".json"))
    .toSorted()
    .map((path) => ({ name: path.slice(0, path.lastIndexOf("/")), file: join(ROOT, kind, path) }));
}

function readJson(file: string): unknown {
  return JSON.parse(readFileSync(file, "utf8"));
}

describe("valid fixtures parse", () => {
  test.each(fixtureFiles("valid"))("$name: $file", ({ name, file }) => {
    const result = schemaFor(name).safeParse(readJson(file));
    expect(result.error?.issues ?? []).toEqual([]);
  });
});

describe("invalid fixtures are refused", () => {
  test.each(fixtureFiles("invalid"))("$name: $file", ({ name, file }) => {
    const fixture = readJson(file) as { why: string; input: unknown };
    expect(fixture.why.length, "every invalid fixture says why it must fail").toBeGreaterThan(0);
    expect(schemaFor(name).safeParse(fixture.input).success).toBe(false);
  });
});

describe("fixtures frozen from released app versions still parse", () => {
  const released = fixtureFiles("released").map(({ name, file }) => ({ name: name.replace(/^[^/]+\//, ""), file }));
  test.each(released)("$name: $file", ({ name, file }) => {
    const result = schemaFor(name).safeParse(readJson(file));
    expect(result.error?.issues ?? [], "A released app sends this. Make the change additive.").toEqual([]);
  });

  test("a released fixture's path names a version and a schema", () => {
    expect(released.every(({ name }) => name.length > 0 && !name.startsWith("/"))).toBe(true);
  });
});
