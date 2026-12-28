// The tool list an AI reads before the first question: light, readable by every
// AI, and never stricter than the contract the server checks calls against.
import { describe, expect, test } from "vitest";
import { z } from "zod";
import { toolDefinitions } from "../src/mcp/jsonSchema.ts";
import { leanInput, leanOutput } from "../src/mcp/leanSchema.ts";
import { TOOLS } from "../src/mcp/tools.ts";

/** What a lifter's AI is sent, in characters. It was 178,164 before leanSchema.ts. */
const LIST_LIMIT = 100_000;

const listed = toolDefinitions()
  .filter((tool) => tool.audience === "lifter")
  .map(({ scope: _scope, audience: _audience, ...tool }) => tool);

const inputOf = (name: string) => {
  const tool = listed.find((candidate) => candidate.name === name);
  return z.fromJSONSchema(tool?.inputSchema ?? false);
};
const contractOf = (name: string) => TOOLS.find((tool) => tool.name === name)?.input ?? z.never();

const slot = {
  exercise_id: "back-squat",
  sets: 3,
  reps: { min: 5, max: 5 },
  target: { kind: "pct_e1rm", pct: 75, max_lb: null },
  superset: null,
  rest_s: null,
  by_set: null,
  by_week: [{ week: 2, pct: 80 }],
};
const day = { name: "Squat", weekday: "mon", prescriptions: [slot] };
const write = { reason: "Build your squat over two phases.", idempotency_key: "one" };
const program = {
  name: "Squat",
  goal: "strength",
  weeks: 4,
  deload: { weeks: [4] },
  days: [day],
  phase_name: "Build",
  later_phases: [{ name: "Peak", weeks: 3, deload: null, focus: ["quads"], days: [day] }],
};
const CALLS = [
  ["validate_program", { program }],
  ["propose_program", { program, ...write }],
  [
    "propose_program_change",
    {
      program_id: "prg_01JQ0000000000000000000001",
      base_version: 1,
      effective_from_week: 2,
      title: "More squats",
      changes: [
        { op: "update_prescription", slot_key: "squat.1", set: { target: slot.target, rest_s: null } },
        { op: "add_exercise", day_key: "squat", after_slot_key: null, prescription: slot },
        { op: "add_day", day },
        { op: "set_progression", progression: { kind: "double", miss_action: "drop_5" } },
      ],
      ...write,
    },
  ],
] as const;

describe("the tool list", () => {
  test("stays light enough to read before the first question", () => {
    expect(
      JSON.stringify(listed).length,
      "Shorten a description, or see src/mcp/leanSchema.ts. An AI may read all of it at the start of every chat.",
    ).toBeLessThanOrEqual(LIST_LIMIT);
  });

  test("points nowhere with $ref, which Gemini refuses", () => {
    expect(JSON.stringify(listed)).not.toMatch(/"\$(ref|defs)"/);
  });

  test.each(CALLS)("%s allows a whole call that the contract allows", (name, call) => {
    expect(contractOf(name).safeParse(call).error?.issues ?? []).toEqual([]);
    expect(inputOf(name).safeParse(call).error?.issues ?? []).toEqual([]);
  });

  test("still refuses a program whose later phase has no days", () => {
    const [phase] = program.later_phases;
    const broken = { ...program, later_phases: [{ ...phase, days: undefined }] };
    expect(inputOf("validate_program").safeParse({ program: broken }).success).toBe(false);
  });

  test.each(TOOLS.map((tool) => [tool.name, tool] as const))(
    "names every top-level field of %s's result",
    (name, tool) => {
      const output = toolDefinitions().find((candidate) => candidate.name === name)?.outputSchema;
      const whole = z.toJSONSchema(tool.output, { io: "output" });
      expect(Object.keys(output?.properties ?? {})).toEqual(Object.keys(whole.properties ?? {}));
    },
  );
});

describe("a shape used twice", () => {
  const long = z.object({ name: z.string().describe("A long note about the name. ".repeat(12)), size: z.number() });

  test("is written out once, then by where to find it, with what is its own", () => {
    const input = leanInput(
      z.toJSONSchema(z.object({ first: long, second: long.partial().extend({ colour: z.string().optional() }) })),
    );
    expect(input.properties?.second).toEqual({
      type: "object",
      description: "Same fields as first.",
      properties: { colour: { type: "string" } },
      required: [],
    });
  });

  test("is written out again when a field of the same name differs", () => {
    const other = long.extend({ size: z.string() });
    const input = leanInput(z.toJSONSchema(z.object({ first: long, second: other })));
    expect(JSON.stringify(input)).not.toContain("Same fields");
  });
});

test("a result says its types two levels down, and nothing about writing it", () => {
  const deep = z.object({ a: z.object({ b: z.object({ c: z.string() }), n: z.number().min(1).nullable() }) });
  expect(leanOutput(z.toJSONSchema(deep))).toEqual({
    type: "object",
    properties: {
      a: { type: "object", properties: { b: { type: "object" }, n: { type: ["number", "null"] } } },
    },
    required: ["a"],
  });
});

test("a result that fits two choices alike once shortened still fits", () => {
  const choice = z.discriminatedUnion("kind", [
    z.object({ kind: z.literal("load"), load_lb: z.number() }),
    z.object({ kind: z.literal("days"), days: z.number() }),
  ]);
  const deep = z.object({ goals: z.array(z.object({ was: z.object({ target: choice }), target: choice })) });
  const load = { kind: "load", load_lb: 225 };
  const lean = leanOutput(z.toJSONSchema(deep));
  expect(JSON.stringify(lean)).not.toContain("oneOf");
  expect(z.fromJSONSchema(lean).safeParse({ goals: [{ was: { target: load }, target: load }] }).success).toBe(true);
});
