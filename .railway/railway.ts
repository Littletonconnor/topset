// The Railway project that hosts the API and MCP server: one always-on Node 24
// service on one server, deployed from the server branch, in the same region as the
// Supabase database. Beside it, the website: files on Railway's CDN, with no server. `railway config plan` shows any drift from the live project.
import { defineRailway, github, preserve, service } from "railway/iac";

/** The files whose change deploys the server. */
const WATCHED = {
  watchPatterns: [
    "/apps/api/**",
    "/packages/catalog/**",
    "/packages/schema/**",
    "/packages/training/**",
    "/package.json",
    "/pnpm-lock.yaml",
    "/pnpm-workspace.yaml",
    "/.nvmrc",
    "/.railway/**",
    "!**/test/**",
    "!**/fixtures/**",
    "!**/screenshots/**",
    "!**/*.test.ts",
    "!**/*.md",
  ],
};

// A Website in Railway: it runs nothing, so it costs nothing, and its files are served from the CDN. This file
// can't say so yet, so the kind and the folder it serves, apps/marketing/out, are set by hand in Railway.
const website = () =>
  service("@topset/marketing", {
    source: github("Littletonconnor/topset", { branch: "server", checkSuites: false }),
    build: {
      builder: "RAILPACK",
      buildCommand: "pnpm --filter @topset/marketing build",
      watchPatterns: [
        "/apps/marketing/**",
        // The programs, lifts and training math the pages are written from.
        "/packages/catalog/**",
        "/packages/schema/**",
        "/packages/training/**",
        "/package.json",
        "/pnpm-lock.yaml",
        "/pnpm-workspace.yaml",
        "/.nvmrc",
        "!**/test/**",
        "!**/fixtures/**",
        "!**/*.md",
      ],
    },
  });

export default defineRailway((_ctx, project) => {
  const api = service("@topset/api", {
    // land.yml moves `server` together with main, to commits that passed every check, so the gate is in the
    // branch. checkSuites, Railway's "Wait for CI", would wait for runs that have nothing to do with it.
    source: github("Littletonconnor/topset", { branch: "server", checkSuites: false }),
    build: {
      // Railpack reads Node from .nvmrc and pnpm from packageManager, then installs with the lockfile.
      // TypeScript runs as is, so installing is the whole build.
      builder: "RAILPACK",
      // A release deploys only when it changes what the server runs: the API, the packages it imports
      // (pnpm check:repo keeps this list in step with apps/api/package.json), and the install inputs.
      // Tests, fixtures and docs never deploy; later "!" patterns win over earlier ones.
      ...WATCHED,
    },
    preDeploy: "node apps/api/scripts/migrate.ts",
    start: "node apps/api/src/main.ts",
    // mcp.gettopset.app is a CNAME in Cloudflare DNS; Railway's own address stays as a fallback.
    // Railway injects PORT=8080 and the API listens on PORT, so the domain targets 8080.
    domains: [{ domain: "mcp.gettopset.app", port: 8080 }],
    // 200 only when the process is up and the database answers.
    healthcheck: "/healthz",
    healthcheckTimeout: 300,
    // US West (California), next to Supabase's us-west-1. One until real users arrive. A second keeps Topset up
    // through a crash, and needs DATABASE_POOL_MAX at 3 first.
    replicas: { "us-west2": 1 },
    // A server that crashes always starts again. When a deploy replaces one, it gets 20 seconds to answer
    // what it already holds (src/finishRequests.ts takes 10) before Railway ends it.
    deploy: { restartPolicyType: "ALWAYS", drainingSeconds: 20 },
    env: {
      NODE_ENV: "production",
      AUTH_MODE: "supabase",
      // Supabase's pooler gives out 15 connections. A deploy runs two servers for a minute (10) and a migration (1).
      DATABASE_POOL_MAX: "5",
      // Supabase's session pooler on port 5432. Set by hand in Railway, never committed.
      DATABASE_URL: preserve(),
      // The topset-api Sentry project's DSN. Set by hand in Railway; without it nothing is sent.
      SENTRY_DSN: preserve(),
      // The Sign in with Apple key, for Delete account to end Apple's grant. Set by hand in Railway.
      APPLE_TEAM_ID: preserve(),
      APPLE_KEY_ID: preserve(),
      APPLE_SIGN_IN_KEY: preserve(),
      // ChatGPT's domain check token for its plugin directory. Set by hand in Railway.
      OPENAI_APPS_CHALLENGE: preserve(),
      // Where a sent link's Get Topset goes: the public TestFlight link, then the App Store. Set by hand in Railway.
      INSTALL_URL: preserve(),
      // Continue with Apple on the page AI apps open. Set by hand once Supabase has the Services ID.
      APPLE_WEB_SIGN_IN: preserve(),
      // Turnstile's site key, for the check before a sign-in code is emailed. Set by hand in Railway.
      TURNSTILE_SITE_KEY: preserve(),
    },
  });

  return project("topset", { resources: [api, website()] });
});
