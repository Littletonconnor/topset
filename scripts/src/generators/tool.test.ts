import { expect, test } from "vitest";
import { planTool } from "./tool.ts";

const tools = 'read({ name: "get_sessions", scope: "training:read" })';
const sources = { "packages/schema/src/mcp/readTraining.ts": "export const GetSessionsInput = z.object({});" };

test("writes a handler and a service, and wires the handler and a sweep case", () => {
  const plan = planTool("get_sessions", sources, tools);
  expect(plan.files.map((file) => file.path)).toEqual([
    "apps/api/src/mcp/getSessions.ts",
    "apps/api/src/services/getSessions.ts",
  ]);
  expect(plan.files[0]?.content).toContain(
    'import { GetSessionsInput, GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";',
  );
  expect(plan.files[0]?.content).toContain("async ({ deps, caller }, input) => getSessions(deps, caller, input),");
  expect(plan.edits.map((edit) => edit.text)).toEqual([
    'import { getSessionsTool } from "./getSessions.ts";',
    "  get_sessions: getSessionsTool,",
    "  get_sessions: { arguments: () => ({}) },",
  ]);
});

test("refuses a tool the contract does not list, or whose input it cannot find", () => {
  expect(() => planTool("get_nothing", sources, tools)).toThrow("Add its contract to @topset/schema first");
  expect(() => planTool("get_sessions", {}, tools)).toThrow("exports GetSessionsInput");
});
