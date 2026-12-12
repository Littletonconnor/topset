// The Railway project that hosts the API and MCP server: one always-on Node 24
// service, deployed from main once CI passes, in the same region as the
// Supabase database. `railway config plan` shows any drift from the live project.
import { defineRailway, github, preserve, service } from "railway/iac";

export default defineRailway((_ctx, project) => {
  const api = service("@topset/api", {
    // checkSuites is Railway's "Wait for CI": a merge deploys only once GitHub's checks pass.
    source: github("Littletonconnor/topset", { branch: "main", checkSuites: true }),
    build: {
      // Railpack reads Node from .nvmrc and pnpm from packageManager, then installs with the lockfile.
      // TypeScript runs as is, so installing is the whole build.
      builder: "RAILPACK",
      watchPatterns: ["apps/api/**", "packages/**", "package.json", "pnpm-lock.yaml", ".nvmrc", ".railway/**"],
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
    },
  });

  return project("topset", { resources: [api] });
});
