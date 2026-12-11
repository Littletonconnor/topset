// The OpenAPI paths object, from the route table in src/routes.ts.
import { z } from "zod";
import { NAMED_SCHEMAS } from "../src/contract.ts";
import { ROUTES } from "../src/routes.ts";
import type { Route, RouteResponse } from "../src/routes.ts";

const ref = (name: string): { $ref: string } => {
  if (!(name in NAMED_SCHEMAS)) {
    throw new Error(`Route schema ${name} is not in NAMED_SCHEMAS (src/contract.ts).`);
  }
  return { $ref: `#/components/schemas/${name}` };
};

const json = (name: string) => ({ "application/json": { schema: ref(name) } });

type JsonSchema = z.core.JSONSchema.BaseSchema;

/** A union of string enums and literals as one string enum, which query parameters in Swift need. */
function flattenStrings(schema: JsonSchema): JsonSchema {
  const parts = schema.anyOf ?? [];
  const values = parts.flatMap((part) =>
    part.type === "string" ? (part.enum ?? (part.const === undefined ? [] : [part.const])) : [],
  );
  if (parts.length === 0 || values.length === 0 || parts.some((part) => part.type !== "string")) {
    return schema;
  }
  const { anyOf: _, ...rest } = schema;
  return { ...rest, type: "string", enum: values };
}

function parameters(route: Route): unknown[] {
  const inPath = Object.entries(route.pathParams ?? {}).map(([name, schema]) => ({
    name,
    in: "path",
    required: true,
    schema: ref(schema),
  }));
  if (route.query === undefined) {
    return inPath;
  }
  const query = z.toJSONSchema(route.query, { io: "input" });
  const required = new Set(query.required ?? []);
  const inQuery = Object.entries(query.properties ?? {}).map(([name, schema]) => ({
    name,
    in: "query",
    required: required.has(name),
    schema: typeof schema === "boolean" ? schema : flattenStrings(schema),
  }));
  return [...inPath, ...inQuery];
}

function response({ description, body }: RouteResponse): unknown {
  return body === undefined ? { description } : { description, content: json(body) };
}

function operation(route: Route): unknown {
  const params = parameters(route);
  return {
    operationId: route.operationId,
    summary: route.summary,
    ...(params.length === 0 ? {} : { parameters: params }),
    ...(route.body === undefined ? {} : { requestBody: { required: true, content: json(route.body) } }),
    responses: Object.fromEntries(Object.entries(route.responses).map(([status, r]) => [status, response(r)])),
    security: [{ bearer: [] }],
  };
}

export function openApiPaths(): Record<string, Record<string, unknown>> {
  const paths: Record<string, Record<string, unknown>> = {};
  for (const route of ROUTES) {
    paths[route.path] = { ...paths[route.path], [route.method]: operation(route) };
  }
  return paths;
}
