// The one line every request ends in (src/requestEvent.ts), and the issues a
// request can raise without anything throwing: it was slow, or the app sent
// what the contract refuses.
import { randomUUID } from "node:crypto";
import type { Context, MiddlewareHandler } from "hono";
import { matchedRoutes, routePath } from "hono/route";
import { METHOD_NAME_ALL } from "hono/router";
import type { Logger } from "../log.ts";
import { RequestIssue, addToEvent, addedToEvent, inRequest, requestRef, tenths } from "../requestEvent.ts";
import { addressCheck } from "./callerAddress.ts";
import type { HttpEnv } from "./context.ts";

/** The phone names its request here, so its failure and this server's line can be read together. */
export const REQUEST_REF_HEADER = "X-Topset-Request";

/** A reply this late is worth an issue: every budget in perf-budgets.json is under half of it. */
export const SLOW_MS = 1000;

const UUID = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/iu;
/** The iPhone app's own User-Agent: Topset/568.1 CFNetwork/... */
const APP_AGENT = /^Topset\/(\d+(?:\.\d+)*) /u;
const CODE = /^[a-z][a-z_]*$/u;
/** MCP names its versions by date. */
const PROTOCOL = /^\d{4}-\d{2}-\d{2}$/u;

/**
 * The route that answered, as registered (/v1/sessions/:id): never the path
 * itself, which carries record ids. The first endpoint that matches answers, so
 * /v1/friends/month is itself and not the /v1/friends/:id registered after it.
 * An endpoint is registered for one method, middleware for all of them.
 */
export function routeOf(c: Context<HttpEnv>): string {
  return matchedRoutes(c).find((route) => route.method !== METHOD_NAME_ALL)?.path ?? routePath(c, -1);
}

const isObject = (value: unknown): value is Record<string, unknown> => typeof value === "object" && value !== null;

/** The code a refusal's body names: {error: "not_found"}, {error: {code: "scope_missing"}} or MCP's numeric one. */
export async function refusalOf(response: Response): Promise<string | null> {
  if (response.status < 400 || response.headers.get("content-type")?.startsWith("application/json") !== true) {
    return null;
  }
  const body: unknown = await response
    .clone()
    .json()
    .catch(() => null);
  const error = isObject(body) ? body.error : null;
  const code = isObject(error) ? error.code : error;
  if (typeof code === "number") {
    return `rpc_${Math.abs(code)}`;
  }
  // Sentry's own filter blanks any value holding "auth", so this code goes by another name.
  if (code === "unauthorized") {
    return "signed_out";
  }
  return typeof code === "string" && CODE.test(code) ? code : null;
}

/** Adds which app and build is calling, and the MCP version an AI speaks: a version the server doesn't know is refused. */
function addClient(c: Context<HttpEnv>): void {
  const build = APP_AGENT.exec(c.req.header("user-agent") ?? "")?.[1];
  if (build !== undefined) {
    addToEvent({ app_build: build });
  }
  const protocol = c.req.header("mcp-protocol-version");
  if (protocol !== undefined) {
    addToEvent({ mcp_version: PROTOCOL.test(protocol) ? protocol : "other" });
  }
}

interface Answered {
  readonly method: string;
  readonly route: string;
  readonly status: number;
  readonly ms: number;
}

/** Issues for a request that answered, but not as it should have. */
function raiseIssues(logger: Logger, answered: Answered): void {
  const { method, route, status, ms } = answered;
  // A route that checked something other than its body (a date in the address, an id that doesn't match) names no field.
  const { caller, refusal = "none", invalid_at: at = "unspecified", invalid_rule: rule = refusal } = addedToEvent();
  if (ms >= SLOW_MS) {
    const err = new RequestIssue("Slow request", [method, route]);
    // Everything known about it, so the issue itself says whether the database, a cold start or our own code took it.
    const uptime = Math.round(process.uptime());
    logger.log("warn", "request slow", { method, route, status, ms, uptime_s: uptime, ...addedToEvent(), err });
  }
  if (status === 400 && caller === "app") {
    const err = new RequestIssue("The app sent what the contract refuses", [method, route, `${at}`, `${rule}`]);
    logger.log("warn", "app request refused", { method, route, err });
  }
}

export function requestLog(logger: Logger): MiddlewareHandler<HttpEnv> {
  return async (c, next) => {
    const sent = c.req.header(REQUEST_REF_HEADER);
    await inRequest(sent !== undefined && UUID.test(sent) ? sent.toLowerCase() : randomUUID(), async () => {
      const started = performance.now();
      await next();
      const ms = tenths(performance.now() - started);
      const { method } = c.req;
      const route = routeOf(c);
      const { status } = c.res;
      c.header(REQUEST_REF_HEADER, requestRef());
      const refusal = await refusalOf(c.res);
      if (refusal !== null) {
        addToEvent({ refusal });
      }
      addClient(c);
      addToEvent({ address_check: addressCheck(c) });
      // Railway asks twice a minute whether the server is up. Only a slow or failed answer is news.
      if (route !== "/healthz" || status !== 200 || ms >= SLOW_MS) {
        logger.log("info", "request", { method, route, status, ms, ...addedToEvent() });
      }
      raiseIssues(logger, { method, route, status, ms });
    });
  };
}
