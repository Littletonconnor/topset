// The HTTP app: request logs, the health check, and everything under /v1
// behind sign-in. The MCP endpoint is /v1 itself (mcp.gettopset.app/v1). With
// Supabase sign-in, also the OAuth metadata and consent page AI apps use.
// App links (/open/*) and the file that lets the iPhone app claim them.
import { Hono } from "hono";
import type { Context } from "hono";
import { routePath } from "hono/route";
import { databaseIsUp } from "../services/health.ts";
import { appLinkRoutes } from "./appLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { feedbackRoutes } from "./feedback.ts";
import { goalRoutes, homeRoutes, insightRoutes, suppressionRoutes } from "./home.ts";
import { metricRoutes } from "./metrics.ts";
import { oauthRoutes } from "./oauth.ts";
import { privacyRoutes } from "./privacyPage.ts";
import { supportRoutes } from "./supportPage.ts";
import { termsRoutes } from "./termsPage.ts";
import { connectionRoutes, gymRoutes, meRoutes, settingsRoutes } from "./profile.ts";
import { reportRoutes } from "./reports.ts";
import { exerciseRoutes, programRoutes } from "./programs.ts";
import { changeRoutes, proposalRoutes } from "./proposals.ts";
import { sessionRoutes } from "./sessions.ts";
import { signIn } from "./signIn.ts";

/**
 * The route that answered, as registered (/v1/sessions/:id): never the path
 * itself, which carries record ids.
 */
function routeOf(c: Context<HttpEnv>): string {
  return routePath(c, -1);
}

export function createHttpApp(options: HttpOptions) {
  const { deps, logger } = options;
  const app = new Hono<HttpEnv>();

  app.use(async (c, next) => {
    const started = performance.now();
    await next();
    const ms = Math.round((performance.now() - started) * 10) / 10;
    logger.log("info", "request", { method: c.req.method, route: routeOf(c), status: c.res.status, ms });
  });

  app.onError((err, c) => {
    logger.log("error", "unhandled", { method: c.req.method, route: routeOf(c), err });
    return c.json({ error: "internal", message: "Something went wrong on Topset's side." }, 500);
  });

  app.get("/healthz", async (c) =>
    (await databaseIsUp(deps)) ? c.json({ ok: true }) : c.json({ ok: false, database: "unreachable" }, 503),
  );

  app.route("/", appLinkRoutes());
  app.route("/", privacyRoutes());
  app.route("/", termsRoutes());
  app.route("/", supportRoutes());

  if (options.oauth !== undefined) {
    app.route("/", oauthRoutes({ ...options, oauth: options.oauth }));
  }

  app.use("/v1", signIn(options));
  app.use("/v1/*", signIn(options));
  app.all("/v1", async (c) => options.mcp(c.req.raw, c.get("caller")));
  app.route("/v1/me", meRoutes(options));
  app.route("/v1/settings", settingsRoutes(options));
  app.route("/v1/gyms", gymRoutes(options));
  app.route("/v1/connections", connectionRoutes(options));
  app.route("/v1/reports", reportRoutes(options));
  app.route("/v1/sessions", sessionRoutes(options));
  app.route("/v1/metrics", metricRoutes(options));
  app.route("/v1/proposals", proposalRoutes(options));
  app.route("/v1/changes", changeRoutes(options));
  app.route("/v1/programs", programRoutes(options));
  app.route("/v1/exercises", exerciseRoutes(options));
  app.route("/v1/feedback", feedbackRoutes(options));
  app.route("/v1/home", homeRoutes(options));
  app.route("/v1/goals", goalRoutes(options));
  app.route("/v1/insights", insightRoutes(options));
  app.route("/v1/suppressions", suppressionRoutes(options));

  return app;
}
