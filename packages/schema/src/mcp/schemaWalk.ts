// Walking a JSON Schema: what the shorter tool schemas are made with.
import type { z } from "zod";

export type JsonSchema = z.core.JSONSchema.BaseSchema;

export const isObject = (value: unknown): value is JsonSchema =>
  typeof value === "object" && value !== null && !Array.isArray(value);

export type Visit = (schema: JsonSchema, path: string) => JsonSchema;

/** The schema with `visit` run on each schema directly inside it, and its own keywords kept. */
export function mapInner(schema: JsonSchema, path: string, visit: Visit): JsonSchema {
  const inner = <T>(value: T, at = path) => (isObject(value) ? visit(value, at) : value);
  const { properties, anyOf, oneOf, items, additionalProperties } = schema;
  const result = { ...schema };
  if (properties !== undefined) {
    const fields = Object.entries(properties);
    result.properties = Object.fromEntries(
      fields.map(([name, field]) => [name, inner(field, path === "" ? name : `${path}.${name}`)]),
    );
  }
  if (anyOf !== undefined) {
    result.anyOf = anyOf.map((choice) => inner(choice));
  }
  if (oneOf !== undefined) {
    result.oneOf = oneOf.map((choice) => inner(choice));
  }
  if (items !== undefined) {
    result.items = Array.isArray(items) ? items.map((item) => inner(item)) : inner(items);
  }
  if (additionalProperties !== undefined) {
    result.additionalProperties = inner(additionalProperties);
  }
  return result;
}
