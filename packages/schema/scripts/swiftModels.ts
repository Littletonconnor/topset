// Writes the SwiftData @Model classes in the app's Store target from the Zod
// contract, so the phone's database and the server's tables can't drift: a
// field added to a schema is a property on the phone after the next pnpm gen.
// Rules, from the JSON Schema of each entity:
//   string, integer, number, boolean -> String, Int, Double, Bool
//   date-time -> Date; null allowed -> optional
//   an enum -> `<name>Raw` String, read through a typed property written by hand
//   an object -> its fields, flattened: steps_lb.barbell -> stepsLbBarbell
//   an array of scalars -> [String] or [Double]; of enums -> `<name>Raw`
//   anything else (unions, arrays of objects) -> `<name>Data`, JSON
// The overrides and phone-only properties are in swiftModelSpecs.ts.
import { z } from "zod";
import { NAMED_SCHEMAS } from "../src/contract.ts";
import type { FieldOverride, SwiftModelSpec } from "./swiftModelSpecs.ts";

const META = new Set(["athlete_id", "created_at", "created_by", "updated_at", "updated_by", "rev", "deleted_at"]);
export const SWIFT_MODELS_DIR = "apps/ios/Packages/TopsetKit/Sources/Store/Generated";

type JsonSchema = z.core.JSONSchema.JSONSchema;

/** A subschema, with JSON Schema's `true` and `false` read as "anything". */
const schemaOf = (value: z.core.JSONSchema._JSONSchema | undefined): JsonSchema =>
  typeof value === "object" ? value : {};

interface Property {
  readonly path: string;
  readonly name: string;
  readonly type: string;
  readonly default: string;
  /** Raw and Data storage stays internal; typed accessors are written by hand. */
  readonly internal: boolean;
}

const camel = (path: string): string =>
  path
    .split(/[._]/)
    .map((word, index) => (index === 0 ? word : word.charAt(0).toUpperCase() + word.slice(1)))
    .join("");

/** The schema without its null branch, and whether null was allowed. */
function unwrapNull(schema: JsonSchema): { schema: JsonSchema; nullable: boolean } {
  const branches = (schema.anyOf ?? []).map(schemaOf);
  const rest = branches.filter((branch) => branch.type !== "null");
  if (branches.length > 0 && rest.length === 1 && rest[0] !== undefined) {
    return { schema: rest[0], nullable: true };
  }
  return { schema, nullable: false };
}

const scalarOf = (schema: JsonSchema | undefined): string | undefined =>
  typeof schema?.type === "string" ? SCALARS[schema.type] : undefined;

const SCALARS: Readonly<Record<string, string>> = {
  string: "String",
  integer: "Int",
  number: "Double",
  boolean: "Bool",
};
const EMPTY: Readonly<Record<string, string>> = {
  String: '""',
  Int: "0",
  Double: "0",
  Bool: "false",
  Date: "Date.now",
};

/** How a field is stored when no override says otherwise: the name suffix and Swift type. */
function storage(schema: JsonSchema): { suffix: string; type: string } {
  if (schema.enum !== undefined) {
    return { suffix: "Raw", type: "String" };
  }
  if (schema.format === "date-time") {
    return { suffix: "", type: "Date" };
  }
  const scalar = scalarOf(schema);
  if (scalar !== undefined) {
    return { suffix: "", type: scalar };
  }
  return schema.type === "array"
    ? arrayStorage(schemaOf(Array.isArray(schema.items) ? undefined : schema.items))
    : JSON_DATA;
}

const JSON_DATA = { suffix: "Data", type: "Data" };

function arrayStorage(item: JsonSchema): { suffix: string; type: string } {
  if (item.enum !== undefined) {
    return { suffix: "Raw", type: "[String]" };
  }
  const scalar = scalarOf(item);
  return scalar === undefined ? JSON_DATA : { suffix: "", type: `[${scalar}]` };
}

/** The type's empty value: nil, [], or the scalar's zero. */
function emptyValue(type: string): string {
  if (type.endsWith("?")) {
    return "nil";
  }
  return type.startsWith("[") ? "[]" : (EMPTY[type] ?? "nil");
}

function property(path: string, field: JsonSchema, override: FieldOverride | undefined): Property {
  const { schema, nullable } = unwrapNull(field);
  const stored = storage(schema);
  const optional = nullable || stored.type === "Data";
  const type = override?.type ?? (optional ? `${stored.type}?` : stored.type);
  const name = override?.name ?? `${camel(path)}${stored.suffix}`;
  return { path, name, type, default: override?.default ?? emptyValue(type), internal: /(Raw|Data)$/.test(name) };
}

function properties(spec: SwiftModelSpec, schema: JsonSchema, prefix = ""): Property[] {
  // Row meta is the server's: skipped on a stored row, which carries athlete_id.
  const meta = prefix === "" && schema.properties?.["athlete_id"] !== undefined ? META : new Set<string>();
  return Object.entries(schema.properties ?? {}).flatMap(([key, value]) => {
    const field = schemaOf(value);
    const path = `${prefix}${key}`;
    if (path === "id" || meta.has(path) || spec.skip?.includes(path) === true) {
      return [];
    }
    const nested = unwrapNull(field).schema;
    const override = spec.fields?.[path];
    if (nested.type === "object" && nested.properties !== undefined && override === undefined) {
      return properties(spec, nested, `${path}.`);
    }
    return [property(path, field, override)];
  });
}

/** One model's Swift source. Throws on an override naming a field the schema doesn't have. */
export function swiftModel(spec: SwiftModelSpec): string {
  const zod = Object.entries(NAMED_SCHEMAS).find(([name]) => name === spec.schema)?.[1];
  if (zod === undefined) {
    throw new Error(`${spec.className}: ${spec.schema} is not a named schema.`);
  }
  const schema: JsonSchema = z.toJSONSchema(zod, { io: "output" });
  const stored = properties(spec, schema);
  const stale = Object.keys(spec.fields ?? {}).filter((path) => !stored.some((entry) => entry.path === path));
  if (stale.length > 0) {
    throw new Error(`${spec.className}: overrides name fields ${spec.schema} doesn't have: ${stale.join(", ")}.`);
  }
  const lines = stored.map(
    (entry) =>
      `    /// \`${entry.path}\`\n    ${entry.internal ? "" : "public "}var ${entry.name}: ${entry.type} = ${entry.default}`,
  );
  const local = (spec.local ?? []).map((line) => `    ${line}`);
  return [
    "// Generated by pnpm gen from packages/schema (scripts/swiftModels.ts). Do not edit.",
    "import Foundation",
    "import SwiftData",
    "",
    `/// ${spec.doc}`,
    `/// Stored fields mirror the contract's \`${spec.schema}\`; typed accessors live in a hand-written extension.`,
    "@Model",
    `public final class ${spec.className} {`,
    "    @Attribute(.unique) public var id: String",
    ...lines,
    ...(local.length > 0 ? ["", "    // On the phone only.", ...local] : []),
    "",
    "    public init(id: String) {",
    "        self.id = id",
    "    }",
    "}",
    "",
  ].join("\n");
}
