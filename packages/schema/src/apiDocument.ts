// Reads the parts of an openapi.json that two versions of the API are compared
// on: its calls, and what each schema allows.
import { z } from "zod";

export const Json = z.record(z.string(), z.unknown());
export type Json = z.infer<typeof Json>;

export const Operation = z.object({
  operationId: z.string(),
  parameters: z.array(z.object({ name: z.string(), required: z.boolean().default(false) })).default([]),
  requestBody: z.unknown().optional(),
  responses: z.record(z.string(), z.unknown()),
});
export type Operation = z.infer<typeof Operation>;
export const ApiDocument = z.object({
  paths: z.record(z.string(), z.record(z.string(), Operation)),
  components: z.object({ schemas: z.record(z.string(), Json) }),
});
export type ApiDocument = z.infer<typeof ApiDocument>;

export const child = (node: Json, key: string): Json => Json.safeParse(node[key]).data ?? {};
export const list = (node: Json, key: string): unknown[] => z.array(z.unknown()).safeParse(node[key]).data ?? [];
const nodes = (node: Json, key: string): Json[] => z.array(Json).safeParse(node[key]).data ?? [];

/** One side's schema with its name, `$ref`s followed. */
export interface Side {
  readonly doc: ApiDocument;
  readonly node: Json;
}

export function followed({ doc, node }: Side): Side & { readonly name: string | null } {
  const ref = z.string().safeParse(node.$ref).data;
  if (ref === undefined) {
    return { doc, node, name: null };
  }
  const name = ref.slice(ref.lastIndexOf("/") + 1);
  return { doc, node: doc.components.schemas[name] ?? {}, name };
}

/** The values a schema allows by name; null when it allows more than a list. */
export function valuesOf(node: Json): unknown[] | null {
  if ("const" in node) {
    return [node.const];
  }
  return Array.isArray(node.enum) ? node.enum : null;
}

/** `string`, or `null,string`: what a value can be. */
export const typesOf = (node: Json): string[] => {
  const type = node.type;
  return (Array.isArray(type) ? type : [type]).filter((each) => typeof each === "string").toSorted();
};

export const variantsOf = (node: Json): Json[] => [...nodes(node, "anyOf"), ...nodes(node, "oneOf")];

export const bodyOf = (part: unknown): Json => {
  const content = child(Json.safeParse(part).data ?? {}, "content");
  return child(child(content, "application/json"), "schema");
};
