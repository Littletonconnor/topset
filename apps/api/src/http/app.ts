// The HTTP app: request logs, the health check, and everything under /v1
// behind sign-in. The MCP endpoint is /v1 itself (mcp.gettopset.app/v1). With
// Supabase sign-in, also the OAuth metadata and consent page AI apps use.
// App links (/open/*) and the file that lets the iPhone app claim them.
import { Hono } from "hono";
import type { Context } from "hono";
import { pingDatabase } from "../services/health.ts";
import { isMissingProfile } from "../services/missingProfile.ts";
import { isUnreachable } from "../services/unreachable.ts";
import { aiGuideRoutes } from "./aiGuidePage.ts";
import { appLinkRoutes } from "./appLinks.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { directoryChallengeRoutes } from "./directoryChallenge.ts";
import { EARLY_ACCESS_PATH, earlyAccessRoutes, fromTheWebsite } from "./earlyAccess.ts";
import { featureRoutes, openFeatureRoutes } from "./features.ts";
import { feedbackRoutes } from "./feedback.ts";
import { friendLinkRoutes } from "./friendLinkPage.ts";
import { friendsRoutes } from "./friends.ts";
import { goalRoutes, homeRoutes, insightRoutes, suppressionRoutes } from "./home.ts";
import { latestRoutes } from "./latest.ts";
import { metricRoutes } from "./metrics.ts";
import { keptRoutes } from "./kept.ts";
import { appleNotificationRoutes, membershipRoutes } from "./membership.ts";
import { oauthRoutes } from "./oauth.ts";
import { lifterOnlyButMcp } from "./lifterOnly.ts";
import { knowOwnExercises } from "./ownExercises.ts";
import { pageImageRoutes } from "./pageImages.ts";
import { pageSecurity } from "./pageSecurity.ts";
import { personCheckRoutes } from "./personCheck.ts";
import { privacyRoutes } from "./privacyPage.ts";
import { programLinkRoutes } from "./programLinkPage.ts";
import { supportRoutes } from "./supportPage.ts";
import { termsRoutes } from "./termsPage.ts";
import { connectionRoutes, gymRoutes, meRoutes, settingsRoutes } from "./profile.ts";
import { reportRoutes } from "./reports.ts";
import { requestLog, routeOf } from "./requestLog.ts";
import { REQUEST_LIMITS, requestLimiter } from "./requestLimits.ts";
import { exerciseRoutes, programRoutes } from "./programs.ts";
import { changeRoutes, proposalRoutes } from "./proposals.ts";
import { sessionChangeRoutes } from "./sessionChanges.ts";
import { sharedLinkRoutes } from "./sharedLinks.ts";
import { sessionRoutes } from "./sessions.ts";
import { signIn } from "./signIn.ts";
import { UPLOAD_BYTES_PER_DAY, uploadLimit } from "./uploadLimit.ts";
import { workoutLinkRoutes } from "./workoutLinkPage.ts";

/** Whether the server and its database are up, for Railway's checks. */
function healthCheck({ deps, logger }: Pick<HttpOptions, "deps" | "logger">) {
  return async (c: Context<HttpEnv>) => {
    try {
      await pingDatabase(deps);
      return c.json({ ok: true });
    } catch (error) {
      logger.log("error", "database unreachable", { err: error });
      return c.json({ ok: false, database: "unreachable" }, 503);
    }
  };
}

/** What a request that threw is answered: whose fault it was, and whether to send it again. */
function failed(logger: HttpOptions["logger"]) {
  return (err: Error, c: Context<HttpEnv>) => {
    if (isMissingProfile(err)) {
      // The profile is on its way from the same phone, and a 5xx is what every app build sends again soon.
      logger.log("warn", "write before profile", { method: c.req.method, route: routeOf(c) });
      return c.json({ error: "profile_missing", message: "Send the profile first, then this again." }, 503);
    }
    if (isUnreachable(err)) {
      // The uptime check raises the alarm. The phone keeps the change and sends it once this has passed.
      logger.log("warn", "service unreachable", { method: c.req.method, route: routeOf(c), err });
      c.header("Retry-After", "60");
      return c.json(
        { error: "unreachable", message: "Topset can't be reached right now. Try again in a minute." },
        503,
      );
    }
    logger.log("error", "unhandled", { method: c.req.method, route: routeOf(c), err });
    return c.json({ error: "internal", message: "Something went wrong on Topset's side." }, 500);
  };
}

/** What anyone can open without signing in: the pages, their pictures, the links lifters send and where an AI signs in. */
function publicPages(app: Hono<HttpEnv>, options: HttpOptions): void {
  app.route("/", appLinkRoutes()).route("/", friendLinkRoutes(options)).route("/", programLinkRoutes(options));
  app.route("/", workoutLinkRoutes(options)).route("/", pageImageRoutes(options));
  app.route("/", privacyRoutes()).route("/", termsRoutes());
  app.route("/", supportRoutes()).route("/", appleNotificationRoutes(options));
  app.route("/", aiGuideRoutes()).route("/", openFeatureRoutes(options)).route("/", earlyAccessRoutes(options));
  app.route("/", directoryChallengeRoutes(options.openaiChallenge));
  if (options.oauth !== undefined) {
    app.route("/", oauthRoutes({ ...options, oauth: options.oauth }));
    app.route("/", personCheckRoutes(options.oauth.turnstileSiteKey));
  }
}

export function createHttpApp(options: HttpOptions) {
  const { deps, logger } = options;
  const app = new Hono<HttpEnv>();

  app.use(requestLog(logger), pageSecurity);

  app.onError(failed(logger));

  // First, so the website can read a limit's answer too.
  app.use(EARLY_ACCESS_PATH, fromTheWebsite);

  // Every request meets the body ceiling; anything outside /v1 counts against
  // its address, and /v1 counts in sign-in, against the address or the lifter.
  const limiter = requestLimiter(options.limits ?? REQUEST_LIMITS, deps.now, logger);
  app.use(limiter.body, limiter.anonymous);

  app.get("/healthz", healthCheck(options));

  publicPages(app, options);
  const signedIn = signIn({ ...options, limiter });
  app.use("/v1", signedIn);
  app.use("/v1/*", signedIn);
  app.use("/v1/*", uploadLimit(UPLOAD_BYTES_PER_DAY, deps.now, logger));
  // Everything under /v1 is the app's own. An AI has MCP, at /v1 itself, where its scopes and limits hold.
  app.use("/v1/*", lifterOnlyButMcp);
  app.all("/v1", async (c) => options.mcp(c.req.raw, c.get("caller")));
  knowOwnExercises(app, options);
  app.route("/v1/me", meRoutes(options));
  app.route("/v1/settings", settingsRoutes(options));
  app.route("/v1/gyms", gymRoutes(options));
  app.route("/v1/connections", connectionRoutes(options));
  app.route("/v1/latest", latestRoutes(options)).route("/v1/features", featureRoutes(options));
  app.route("/v1/reports", reportRoutes(options));
  app.route("/v1/sessions/changes", sessionChangeRoutes(options)).route("/v1/sessions", sessionRoutes(options));
  app.route("/v1/metrics", metricRoutes(options));
  app.route("/v1/proposals", proposalRoutes(options));
  app.route("/v1/changes", changeRoutes(options));
  app.route("/v1/programs", programRoutes(options));
  app.route("/v1/exercises", exerciseRoutes(options));
  app.route("/v1/feedback", feedbackRoutes(options));
  app.route("/v1/friends", friendsRoutes(options)).route("/v1/links", sharedLinkRoutes(options));
  app.route("/v1/home", homeRoutes(options)).route("/v1/kept", keptRoutes(options));
  app.route("/v1/membership", membershipRoutes(options)).route("/v1/goals", goalRoutes(options));
  app.route("/v1/insights", insightRoutes(options));
  app.route("/v1/suppressions", suppressionRoutes(options));

  return app;
}
