// Supabase sign-in end to end, over real HTTP: the app's token signs in as the
// lifter, an AI app finds where to sign in from the 401 challenge, and an AI's
// token reaches MCP with exactly the scopes the lifter granted on the consent
// page (test/oauthConsent.test.ts). Supabase itself is faked.
import { createHash, randomUUID } from "node:crypto";
import { consentPage } from "../src/http/consentPage.ts";
import { TURNSTILE } from "../src/http/personCheck.ts";
import { AthleteProfile } from "@topset/schema/athlete.ts";
import { ProtectedResourceMetadata } from "@topset/schema/oauth.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { aiConnections } from "../src/db/connections.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { getAthlete } from "../src/services/athletes.ts";
import { userCaller } from "../src/services/caller.ts";
import { bearer, startOAuthServer } from "./oauthServer.ts";
import type { OAuthServer } from "./oauthServer.ts";
import { fakeIssuer, ISSUER, PUBLIC_URL } from "./supabaseIssuer.ts";

let server: OAuthServer;

beforeAll(async () => {
  server = await startOAuthServer();
});

afterAll(async () => server.close());

describe("how an AI app finds where to sign in", () => {
  it("answers a call without a token with a challenge naming the resource metadata", async () => {
    const response = await server.mcp("", "initialize");
    expect(response.status).toBe(401);
    expect(response.headers.get("www-authenticate")).toBe(
      `Bearer realm="topset", resource_metadata="${PUBLIC_URL}/.well-known/oauth-protected-resource/v1"`,
    );
  });

  it("serves metadata naming the MCP resource and Supabase Auth as its authorization server", async () => {
    const paths = ["/.well-known/oauth-protected-resource", "/.well-known/oauth-protected-resource/v1"];
    const answers = await Promise.all(paths.map(async (path) => (await fetch(`${server.served.url}${path}`)).json()));
    for (const answer of answers) {
      expect(ProtectedResourceMetadata.parse(answer)).toMatchObject({
        resource: `${PUBLIC_URL}/v1`,
        authorization_servers: [ISSUER],
      });
    }
  });

  it("serves the consent page, with the project's public key and not framable", async () => {
    const response = await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`);
    expect(response.headers.get("x-frame-options")).toBe("DENY");
    const page = await response.text();
    expect(page).toContain("sb_publishable_test");
    expect(page).toContain(ISSUER);
  });

  it("lets the consent page run its own script and nothing else", async () => {
    const response = await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`);
    const [, code = ""] = /<script>([\s\S]*)<\/script>/.exec(await response.text()) ?? [];
    const hash = createHash("sha256").update(code).digest("base64");
    const policy = response.headers.get("content-security-policy") ?? "";
    expect(policy).toContain(`script-src 'sha256-${hash}'`);
    expect(policy).toContain(`connect-src 'self' ${new URL(ISSUER).origin}`);
    expect(policy).toContain("frame-ancestors 'none'");
  });

  it("takes no sign-in from the page's address, so a link can't sign someone in as another lifter", async () => {
    const page = await (await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`)).text();
    expect(page).not.toContain("location.hash");
  });

  it("leaves Apple Health unticked and names the AI as a separate company", async () => {
    const page = await (await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`)).text();
    expect(page).toContain('value="health:read">');
    expect(page).toContain('value="program:propose" checked>');
    expect(page).toContain("is a separate company");
  });

  it("has a tile for each recognised AI app, shown only when the app is verified", async () => {
    const page = await (await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`)).text();
    const tiles = /const M=(\{.*?\});/.exec(page)?.[1] ?? "{}";
    expect(Object.keys(JSON.parse(tiles) as object)).toEqual(["Claude", "ChatGPT", "Gemini", "Grok", "Grok Build"]);
    expect(page).toContain("d.client_verified&&Object.hasOwn(M,d.client_name)");
  });
});

describe("the app's own token", () => {
  it("signs in as the lifter, whose athlete id comes from their Supabase user", async () => {
    const response = await fetch(`${server.served.url}/v1/me`, { headers: bearer(await server.lifterToken()) });
    expect(response.status).toBe(200);
    expect(((await response.json()) as { id: string }).id).toBe(athleteIdForUser(server.sam));
  });

  it("lets a new account create its profile on first sync", async () => {
    const token = await server.lifterToken(randomUUID());
    expect((await fetch(`${server.served.url}/v1/me`, { headers: bearer(token) })).status).toBe(404);
    const profile = AthleteProfile.parse(
      await getAthlete(server.database.deps, userCaller(athleteIdForUser(server.sam))),
    );
    const put = await fetch(`${server.served.url}/v1/me`, {
      method: "PUT",
      headers: bearer(token),
      body: JSON.stringify(profile),
    });
    expect(put.status).toBe(204);
    expect((await fetch(`${server.served.url}/v1/me`, { headers: bearer(token) })).status).toBe(200);
  });

  it("can't call MCP tools: those are for AI connections", async () => {
    expect((await server.mcp(await server.lifterToken(), "initialize")).status).toBe(403);
  });

  it("is refused when expired or signed by another project", async () => {
    const expired = await server.issuer.sign({ sub: server.sam, expiresIn: -10 });
    const stranger = await (await fakeIssuer()).sign({ sub: server.sam });
    const answers = await Promise.all(
      [expired, stranger].map(async (token) => fetch(`${server.served.url}/v1/me`, { headers: bearer(token) })),
    );
    expect(answers.map((answer) => answer.status)).toEqual([401, 401]);
  });
});

describe("an AI's token", () => {
  it("reaches MCP with the scopes the lifter granted, and no others", async () => {
    const clientId = await server.connect("Claude", ["training:read"]);
    const token = await server.issuer.sign({ sub: server.sam, clientId });
    expect((await server.mcp(token, "initialize")).status).toBe(200);
    const listed = (await (await server.mcp(token, "tools/list")).json()) as { result: { tools: { name: string }[] } };
    const names = listed.result.tools.map((tool) => tool.name);
    expect(names).toContain("get_training_summary");
    expect(names).not.toContain("get_readiness");
    expect(names).not.toContain("propose_program");
  });

  it("is refused for a client the lifter never approved, or one they revoked", async () => {
    const unknown = await server.issuer.sign({ sub: server.sam, clientId: randomUUID() });
    expect((await server.mcp(unknown, "initialize")).status).toBe(401);
    const clientId = await server.connect("ChatGPT", ["training:read"]);
    await server.database.deps.db
      .update(aiConnections)
      .set({ revokedAt: new Date() })
      .where(eq(aiConnections.oauthClientId, clientId));
    expect((await server.mcp(await server.issuer.sign({ sub: server.sam, clientId }), "initialize")).status).toBe(401);
  });

  it("can't use the app's own routes", async () => {
    const clientId = await server.connect("Claude", ["training:read", "health:read"]);
    const token = await server.issuer.sign({ sub: server.sam, clientId });
    expect((await fetch(`${server.served.url}/v1/settings`, { headers: bearer(token) })).status).toBe(403);
  });
});

describe("signing in on the consent page", () => {
  it("offers Continue with Apple only once Supabase can do it in a browser", () => {
    const config = { issuer: ISSUER, publishableKey: "sb_publishable_test" };
    expect(consentPage({ ...config, appleSignIn: true }).html).toContain('id="apple"');
    expect(consentPage({ ...config, appleSignIn: false }).html).not.toContain('id="apple"');
  });

  it("loads the check that a person is asking only once it has a key", () => {
    const config = { issuer: ISSUER, publishableKey: "sb_publishable_test", appleSignIn: false };
    const without = consentPage(config);
    expect(without.html + without.policy).not.toContain(TURNSTILE);
    const { html, policy } = consentPage({ ...config, turnstileSiteKey: "1x00000000000000000000AA" });
    expect(html).toContain(`<script src="${TURNSTILE}/`);
    expect(policy).toMatch(new RegExp(`script-src 'sha256-\\S+' ${TURNSTILE}; frame-src ${TURNSTILE}; connect-src`));
  });

  it("takes a code of six or eight digits", () => {
    const { html } = consentPage({ issuer: ISSUER, publishableKey: "sb_publishable_test", appleSignIn: false });
    expect(html).toContain('id="code" autocomplete="one-time-code" maxlength="8"');
  });

  it("lets a lifter who signed in to an empty account sign in another way", async () => {
    const page = await (await fetch(`${server.served.url}/oauth/consent?authorization_id=abc`)).text();
    expect(page).toContain('id="switch"');
    expect(page).toContain("You › Account shows how you signed in");
  });
});
