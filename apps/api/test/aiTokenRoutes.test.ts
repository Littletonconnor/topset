// An AI's token reaches Topset through MCP alone. Every route the app uses
// refuses it, whatever the lifter let that AI do, so its scopes and limits
// hold and each change it makes can be undone.
import { afterAll, beforeAll, expect, it } from "vitest";
import { bearer, startOAuthServer } from "./oauthServer.ts";
import type { OAuthServer } from "./oauthServer.ts";

const EVERY_SCOPE = ["training:read", "health:read", "program:propose", "log:write", "notes:write"];
let server: OAuthServer;

beforeAll(async () => {
  server = await startOAuthServer();
});

afterAll(async () => server.close());

it("every route the app uses refuses an AI's token, and MCP still answers it", async () => {
  const clientId = await server.connect("Claude", EVERY_SCOPE);
  const token = await server.issuer.sign({ sub: server.sam, clientId });
  const routes = server.served.routes.filter((route) => route.includes(" /v1/"));
  expect(routes).toContain("PUT /v1/sessions/:id");
  const answers = await Promise.all(
    routes.map(async (route) => {
      const [method = "", path = ""] = route.split(" ");
      const url = `${server.served.url}${path.replaceAll(/:\w+/g, "x")}`;
      return { route, status: (await fetch(url, { method, headers: bearer(token) })).status };
    }),
  );
  expect(answers.filter(({ status }) => status !== 403)).toEqual([]);
  expect((await server.mcp(token, "tools/list")).status).toBe(200);
});
