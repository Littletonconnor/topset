// Reshapes the generated JSON Schemas so OpenAPI code generators, the Swift one included, read them well.
import type { z } from "zod";
import { NAMED_SCHEMAS } from "../src/contract.ts";

export type JsonSchema = z.core.JSONSchema.BaseSchema;

/**
 * OpenAPI wants a discriminator on each tagged union so code generators can
 * pick the variant from the tag instead of trying each one in turn.
 */
export function addDiscriminators(schemas: Record<string, JsonSchema>): void {
  for (const [id, zodSchema] of Object.entries(NAMED_SCHEMAS)) {
    const propertyName = discriminatorOf(zodSchema);
    if (propertyName === null) {
      continue;
    }
    const target = schemas[id];
    if (target?.oneOf === undefined) {
      throw new Error(`Tagged union ${id} did not generate oneOf`);
    }
    const mapping: Record<string, string> = {};
    for (const variant of target.oneOf) {
      const [tag, ref] = variantTag(schemas, variant, propertyName) ?? [];
      if (tag === undefined || ref === undefined) {
        throw new Error(
          `Every variant of ${id} must be a named schema with a literal "${propertyName}". Add it to NAMED_SCHEMAS.`,
        );
      }
      mapping[tag] = ref;
    }
    target.discriminator = { propertyName, mapping };
  }
}

/** The tag property of a Zod discriminated union, or null for any other schema. */
function discriminatorOf(zodSchema: z.core.$ZodType): string | null {
  const def = zodSchema._zod.def;
  if (def.type !== "union" || !("discriminator" in def)) {
    return null;
  }
  return typeof def.discriminator === "string" ? def.discriminator : null;
}

/** A union variant's literal tag and its $ref, or undefined when the variant is not a named schema with one. */
function variantTag(
  schemas: Record<string, JsonSchema>,
  variant: JsonSchema,
  propertyName: string,
): readonly [string, string] | undefined {
  const ref = variant.$ref;
  if (ref === undefined) {
    return undefined;
  }
  const property = schemas[ref.replace("#/components/schemas/", "")]?.properties?.[propertyName];
  const tag = typeof property === "object" ? property.const : undefined;
  return typeof tag === "string" ? [tag, ref] : undefined;
}

/** The non-null half of `anyOf: [X, {type: "null"}]`, or undefined for any other shape. */
function nullableInner(schema: JsonSchema): JsonSchema | undefined {
  const options = schema.anyOf;
  if (options?.length !== 2) {
    return undefined;
  }
  const others = options.filter((option) => option.type !== "null");
  return others.length === 1 ? others[0] : undefined;
}

/**
 * Zod writes a nullable field as `anyOf: [X, {type: "null"}]`, which
 * swift-openapi-generator cannot read: it drops the whole property. Rewrite
 * each one into a form it reads as a Swift Optional. An inline type becomes
 * `type: [T, "null"]`. A `$ref` cannot carry null, so it stays a plain `$ref`
 * and leaves `required`. The API still sends every key, as the Zod contract
 * says; Swift decodes a missing key and a null the same way.
 */
export function swiftReadableNullables(schema: JsonSchema): void {
  const properties = schema.properties ?? {};
  for (const [key, property] of Object.entries(properties)) {
    if (typeof property !== "object") {
      continue;
    }
    rewriteNullable(schema, key, property);
    swiftReadableNullables(property);
  }
  const children = [schema.items, ...(schema.anyOf ?? []), ...(schema.oneOf ?? [])];
  for (const child of children) {
    if (typeof child === "object" && !Array.isArray(child)) {
      swiftReadableNullables(child);
    }
  }
}

/** Rewrites one nullable property of `schema` in place, as swiftReadableNullables describes. */
function rewriteNullable(schema: JsonSchema, key: string, property: JsonSchema): void {
  const inner = nullableInner(property);
  if (inner === undefined) {
    return;
  }
  if (inner.$ref !== undefined) {
    if (schema.properties !== undefined) {
      schema.properties[key] = { $ref: inner.$ref };
    }
    if (schema.required !== undefined) {
      schema.required = schema.required.filter((name) => name !== key);
    }
  } else if (typeof inner.type === "string") {
    delete property.anyOf;
    Object.assign(property, inner, { type: [inner.type, "null"] });
  }
}
