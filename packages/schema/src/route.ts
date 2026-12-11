// The shape of one REST route as data. The table itself is in routes.ts.
import type { z } from "zod";

export type Method = "get" | "put" | "post" | "delete";

export interface RouteResponse {
  readonly description: string;
  /** A schema name from contract.ts; omitted for an empty reply. */
  readonly body?: string;
}

export interface Route {
  /** The Swift client's method name. */
  readonly operationId: string;
  readonly method: Method;
  /** OpenAPI form: "/v1/sessions/{id}". */
  readonly path: string;
  readonly summary: string;
  /** Each `{name}` in the path and the schema name of its value. */
  readonly pathParams?: Readonly<Record<string, string>>;
  /** Each key is one query parameter. */
  readonly query?: z.ZodObject;
  readonly body?: string;
  readonly responses: Readonly<Record<number, RouteResponse>>;
}

/** Every route behind sign-in answers 401 the same way. */
export const signedOut: Record<number, RouteResponse> = {
  401: { description: "No valid bearer token. Sign in again.", body: "HttpError" },
};

/** "GET /v1/sessions/:id", as Hono and the route sweep name a route. */
export function routeKey(route: Route): string {
  return `${route.method.toUpperCase()} ${route.path.replaceAll(/\{(\w+)\}/g, ":$1")}`;
}
