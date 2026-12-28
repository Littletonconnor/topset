// Makes the tool list light enough to read before the first question. An AI may load every
// tool's schemas at the start of a chat, so a shape is spelled out once per tool and results
// are described only as deep as a reader needs. Never with $ref: Gemini's API refuses it, and
// other clients send such arguments as strings. The server checks every call against Zod, so
// a schema here may say less than the contract, but never refuse what the contract accepts.
import { sayOnce } from "./sayOnce.ts";
import { isObject, mapInner } from "./schemaWalk.ts";
import type { JsonSchema, Visit } from "./schemaWalk.ts";

/** How many levels of a result's objects are listed field by field. */
const RESULT_DEPTH = 2;
/** A result's longer lists of values, such as every kind of equipment, read as plain strings. */
const RESULT_ENUM_LENGTH = 5;
/** Zod writes these on every whole number; they say nothing. */
const SAFE_INTEGERS: ReadonlySet<unknown> = new Set([Number.MAX_SAFE_INTEGER, Number.MIN_SAFE_INTEGER]);
/** What an AI needs to fill in a field, but not to read one. */
const RULES_FOR_WRITING = new Set([
  "additionalProperties",
  "default",
  "exclusiveMinimum",
  "format",
  "maxItems",
  "maxLength",
  "maximum",
  "minItems",
  "minLength",
  "minimum",
  "pattern",
]);

/** A field that may be left out is not in `required`, so a default of null adds nothing. */
const saysSomething = ([key, value]: [string, unknown]): boolean =>
  key !== "$schema" &&
  !(key === "default" && value === null) &&
  !((key === "maximum" || key === "minimum") && SAFE_INTEGERS.has(value));

const withoutNoise: Visit = (schema, path) =>
  mapInner(Object.fromEntries(Object.entries(schema).filter(saysSomething)), path, withoutNoise);

/** What a tool takes: every rule kept, each long shape once. */
export function leanInput(schema: JsonSchema): JsonSchema {
  return sayOnce(withoutNoise(schema, ""));
}

/** "string or null" in one line, for a value with nothing else to say. */
function nullable(schema: JsonSchema): JsonSchema {
  const [value, nothing, ...more] = schema.anyOf ?? [];
  const plain =
    isObject(value) && Object.keys(value).length === 1 && typeof value.type === "string" ? value.type : null;
  if (plain === null || !isObject(nothing) || nothing.type !== "null" || more.length > 0) {
    return schema;
  }
  const { anyOf: _choices, ...rest } = schema;
  // JSON Schema allows a list of types; Zod's type for it names only one.
  return Object.assign(rest, { type: [plain, "null"] });
}

/**
 * A choice whose options may look alike once their detail is gone: each kept once, and any may match.
 * As `oneOf` a value that fits two would be refused, and clients check results against this schema.
 */
function anyChoice(schema: JsonSchema): JsonSchema {
  const { oneOf, ...rest } = schema;
  if (oneOf === undefined) {
    return schema;
  }
  const choices = [...new Map(oneOf.map((choice) => [JSON.stringify(choice), choice])).values()];
  const [only] = choices;
  return choices.length === 1 && isObject(only) ? { ...only, ...rest } : { ...rest, anyOf: choices };
}

/** What a tool returns: its fields and their types two levels down, without the rules for writing them. */
export function leanOutput(schema: JsonSchema): JsonSchema {
  const visitAt =
    (depth: number): Visit =>
    (current, path) => {
      const kept: JsonSchema = Object.fromEntries(
        Object.entries(current).filter(
          ([key, value]) =>
            !(RULES_FOR_WRITING.has(key) && !isObject(value)) &&
            !(key === "enum" && Array.isArray(value) && value.length > RESULT_ENUM_LENGTH) &&
            !(key === "required" && depth < RESULT_DEPTH) &&
            !(key === "properties" && depth === 0),
        ),
      );
      return nullable(anyChoice(mapInner(kept, path, visitAt("properties" in current ? depth - 1 : depth))));
    };
  return visitAt(RESULT_DEPTH)(withoutNoise(schema, ""), "");
}
