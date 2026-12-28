// JSON Schema for the contract, as clients and code generators read it.
// pnpm gen writes it to openapi.json and mcp-tools.json; the MCP server serves
// the same tool definitions, so the list a client sees is the committed one.
import { z } from "zod";
import { CatalogExerciseID, CustomExerciseID, ExerciseID } from "../ids.ts";
import { RPE_VALUES, Rpe } from "../primitives.ts";
import { ProgramSpec } from "../program.ts";
import { leanInput, leanOutput } from "./leanSchema.ts";
import { annotationsOf } from "./toolContract.ts";
import { TOOLS } from "./tools.ts";

type JsonSchema = z.core.JSONSchema.BaseSchema;

/** Either id pattern, as one regex: "back-squat" or "cx_01JE…". */
const EXERCISE_ID_PATTERN = `^(${[CatalogExerciseID, CustomExerciseID].map(patternOf).join("|")})$`;

function patternOf(schema: z.ZodString | z.core.$ZodBranded<z.ZodString, string>): string {
  const pattern = z.toJSONSchema(schema).pattern;
  if (pattern === undefined) {
    throw new Error("Expected a string schema with a regex");
  }
  return pattern.replace(/^\^/, "").replace(/\$$/, "");
}

function replace(jsonSchema: JsonSchema, replacement: JsonSchema): void {
  for (const key of Object.keys(jsonSchema)) {
    Reflect.deleteProperty(jsonSchema, key);
  }
  Object.assign(jsonSchema, replacement);
}

/**
 * Shapes that read better, and generate better Swift, written by hand:
 * - RPE, a union of number literals, as one number enum.
 * - An exercise id, a union of two string patterns, as one string.
 * - Dates keep their format and drop Zod's long validation regex, which only
 *   bloats the schemas an AI reads. The server still validates with Zod.
 */
export function override(ctx: { zodSchema: z.core.$ZodTypes; jsonSchema: JsonSchema }): void {
  const { zodSchema, jsonSchema } = ctx;
  if (zodSchema === Rpe) {
    replace(jsonSchema, { type: "number", enum: [...RPE_VALUES] });
  }
  if (zodSchema === ExerciseID) {
    replace(jsonSchema, { type: "string", pattern: EXERCISE_ID_PATTERN });
  }
  if (jsonSchema.format === "date" || jsonSchema.format === "date-time") {
    delete jsonSchema.pattern;
  }
}

/** Every tool as MCP lists it, plus its scope, in contract order. */
export function toolDefinitions() {
  return TOOLS.map((tool) => ({
    name: tool.name,
    title: tool.title,
    description: tool.description,
    scope: tool.scope,
    audience: tool.audience,
    annotations: annotationsOf(tool),
    inputSchema: leanInput(z.toJSONSchema(tool.input, { io: "input", override })),
    outputSchema: leanOutput(z.toJSONSchema(tool.output, { io: "output", override })),
  }));
}

/** The program validate_program and propose_program take, served as topset://schema/program. */
export function programJsonSchema() {
  return {
    title: "Topset program",
    ...z.toJSONSchema(ProgramSpec, { io: "input", override }),
  };
}
