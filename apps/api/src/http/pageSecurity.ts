// What a browser is told about every answer: load nothing a page didn't name,
// never show it inside another site, stay on HTTPS, and don't pass its address
// on. A route that runs a script sends its own policy.
import { createHash } from "node:crypto";
import { createMiddleware } from "hono/factory";
import type { HttpEnv } from "./context.ts";

const POLICY = "Content-Security-Policy";
const A_YEAR_S = 31_536_000;

/** Topset's pages: their own styles and pictures, no script, no form that leaves the page, no frame around them. */
const PLAIN_PAGE = [
  "default-src 'none'",
  "style-src 'unsafe-inline'",
  "img-src 'self'",
  "base-uri 'none'",
  "form-action 'none'",
  "frame-ancestors 'none'",
].join("; ");

/** The policy of a page that runs one script of its own. With `reaches` it also calls this API and that address. */
export function scriptedPage(script: string, reaches?: string): string {
  const hash = createHash("sha256").update(script).digest("base64");
  const calls = reaches === undefined ? "" : `; connect-src 'self' ${reaches}`;
  return `${PLAIN_PAGE}; script-src 'sha256-${hash}'${calls}`;
}

/** Set before the route runs, so a route's own policy replaces this one. */
export const pageSecurity = createMiddleware<HttpEnv>(async (c, next) => {
  c.header(POLICY, PLAIN_PAGE);
  c.header("X-Frame-Options", "DENY");
  c.header("X-Content-Type-Options", "nosniff");
  c.header("Referrer-Policy", "no-referrer");
  c.header("Strict-Transport-Security", `max-age=${A_YEAR_S}`);
  await next();
});
