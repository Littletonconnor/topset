// The sweep's cases for what is served outside the app: the privacy policy,
// terms, help, the AI guide, the website's sign-up and ChatGPT's domain check. Part of
// ROUTE_CASES in sweepRoutes.ts.
import type { RouteCase } from "./sweepRoutes.ts";

const page = (path: string, status = 200): RouteCase => ({
  budget: "mcp_read",
  status,
  signedIn: false,
  make: (ctx) => new Request(`${ctx.url}${path}`),
});

export const PAGE_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /privacy": page("/privacy"),
  "GET /terms": page("/terms"),
  "GET /support": page("/support"),
  "GET /ai": page("/ai"),
  "POST /early-access": {
    budget: "mcp_write",
    status: 204,
    signedIn: false,
    make: (ctx) =>
      new Request(`${ctx.url}/early-access`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ email: "sweep@example.com", from: "reddit" }),
      }),
  },
  "GET /images/:name": page("/images/friend-link.png"),
  // No token is set in tests, so the address answers 404.
  "GET /.well-known/openai-apps-challenge": page("/.well-known/openai-apps-challenge", 404),
};
