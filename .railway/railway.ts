// The Railway project that hosts the API and MCP server: one always-on Node 24
// service, deployed from the server branch, in the same region as the
// Supabase database. `railway config plan` shows any drift from the live project.
import { defineRailway, github, preserve, service } from "railway/iac";

export default defineRailway((_ctx, project) => {
  const api = service("@topset/api", {
    // CI's release job moves `server` to each commit of main whose server checks passed (ci.yml), so the
    // gate is in the branch. checkSuites, Railway's "Wait for CI", would wait for the iPhone build too.
    source: github("Littletonconnor/topset", { branch: "server", checkSuites: false }),
    build: {
      // Railpack reads Node from .nvmrc and pnpm from packageManager, then installs with the lockfile.
      // TypeScript runs as is, so installing is the whole build.
      builder: "RAILPACK",
      // A release deploys only when it changes what the server runs: the API, the packages it imports
      // (pnpm check:repo keeps this list in step with apps/api/package.json), and the install inputs.
      // Tests, fixtures and docs never deploy; later "!" patterns win over earlier ones.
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
    },
    preDeploy: "node apps/api/scripts/migrate.ts",
    start: "node apps/api/src/main.ts",
    // mcp.gettopset.app is a CNAME in Cloudflare DNS; Railway's own address stays as a fallback.
    // Railway injects PORT=8080 and the API listens on PORT, so the domain targets 8080.
    domains: [{ domain: "mcp.gettopset.app", port: 8080 }],
    // 200 only when the process is up and the database answers.
    healthcheck: "/healthz",
    healthcheckTimeout: 300,
    // US West (California), next to Supabase's us-west-1.
    replicas: { "us-west2": 1 },
    env: {
      NODE_ENV: "production",
      AUTH_MODE: "supabase",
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
      // Continue with Apple on the page AI apps open. Set by hand once Supabase has the Services ID.
      APPLE_WEB_SIGN_IN: preserve(),
    },
  });

  return project("topset", { resources: [api] });
});
