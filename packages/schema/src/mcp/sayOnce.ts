// Spells out each long shape once in a schema, and after that by where it
// was: an AI reads "Same fields as program.days." in place of nine thousand
// characters. By name and never with $ref, which Gemini's API refuses and some
// clients send on as a string.
import { isObject, mapInner } from "./schemaWalk.ts";
import type { JsonSchema, Visit } from "./schemaWalk.ts";

/** A shape this long, in characters, is written in full only the first time a tool uses it. */
const REPEAT_LENGTH = 160;
/** The `kind` values of a choice between objects, or null when it is something else. */
function kindsOf(schema: JsonSchema): string[] | null {
  const choices = schema.oneOf ?? [];
  const kinds = choices.flatMap((choice) => {
    const kind = isObject(choice) && isObject(choice.properties) ? choice.properties.kind : undefined;
    return isObject(kind) && typeof kind.const === "string" ? [kind.const] : [];
  });
  return kinds.length === 0 || kinds.length < choices.length ? null : kinds;
}

/** The same field whether or not leaving it out has a default: a change to a lift has none, a new lift does. */
const comparable = (field: unknown): string =>
  JSON.stringify(field, (key, value: unknown) => (key === "default" ? undefined : value));

interface Spelled {
  readonly path: string;
  /** Each field of an object, comparable, by name; empty for anything else. */
  readonly fields: ReadonlyMap<string, string>;
}

const fieldsOf = (schema: JsonSchema): Map<string, string> =>
  new Map(Object.entries(schema.properties ?? {}).map(([name, field]) => [name, comparable(field)]));

/** Whether an object's fields are the first one's, but for a few it has or needs of its own. */
function resembles(fields: ReadonlyMap<string, string>, first: Spelled): boolean {
  const shared = [...fields].filter(([name]) => first.fields.has(name));
  return shared.length * 2 > fields.size && shared.every(([name, field]) => first.fields.get(name) === field);
}

/** An object already spelled out at `first`: what it must have, what is its own, and where to read the rest. */
function briefObject(schema: JsonSchema, first: Spelled): JsonSchema {
  const required = schema.required ?? [];
  const own = Object.entries(schema.properties ?? {}).filter(
    ([name]) => required.includes(name) || !first.fields.has(name),
  );
  return {
    type: "object",
    description: `Same fields as ${first.path}.`,
    properties: Object.fromEntries(own),
    required: [...required],
  };
}

/** Each long shape in full the first time a tool uses it, and by the name of that first place after it. */
export function sayOnce(schema: JsonSchema): JsonSchema {
  const objects: Spelled[] = [];
  const others = new Map<string, string>();
  const visit: Visit = (current, path) => {
    if (JSON.stringify(current).length < REPEAT_LENGTH) {
      return current;
    }
    if (isObject(current.properties)) {
      const fields = fieldsOf(current);
      const first = objects.find((spelled) => spelled.path !== path && resembles(fields, spelled));
      if (first !== undefined) {
        return mapInner(briefObject(current, first), path, visit);
      }
      objects.push({ path, fields });
      return mapInner(current, path, visit);
    }
    const key = comparable(current);
    const first = others.get(key);
    if (first === undefined || first === path) {
      others.set(key, path);
      return mapInner(current, path, visit);
    }
    const kinds = kindsOf(current);
    if (kinds !== null) {
      const properties = { kind: { type: "string" as const, enum: kinds } };
      return { type: "object", description: `Same fields as ${first}.`, properties, required: ["kind"] };
    }
    return mapInner(
      current.description === undefined ? current : { ...current, description: `As ${first}.` },
      path,
      visit,
    );
  };
  return visit(schema, "");
}
