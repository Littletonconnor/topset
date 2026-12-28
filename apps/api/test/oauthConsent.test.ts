// Topset's consent page, over real HTTP with a fake Supabase: it names the AI
// asking, keeps the lifter's chosen scopes on that AI's connection before
// approving, and refuses what a lifter without a profile or an AI may not do.
import { randomUUID } from "node:crypto";
import { ConsentDetails, ConsentRedirect } from "@topset/schema/oauth.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { aiConnections } from "../src/db/connections.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { isSafeRedirect } from "../src/services/consent.ts";
import { bearer, startOAuthServer } from "./oauthServer.ts";
import type { OAuthServer } from "./oauthServer.ts";

let server: OAuthServer;

beforeAll(async () => {
  server = await startOAuthServer();
});

afterAll(async () => server.close());

describe("what the consent page shows", () => {
  it("names the AI asking, and the account it would connect", async () => {
    const started = server.consent.start("Claude.ai");
    const response = await fetch(`${server.served.url}/oauth/consent/${started.id}`, {
      headers: bearer(await server.lifterToken()),
    });
    expect(ConsentDetails.parse(await response.json())).toEqual({
      client_name: "Claude",
      client_verified: true,
      email: "sam@example.com",
      redirect_url: null,
      needs_profile: false,
    });
  });

  it("shows an app that only calls itself Claude by its own name, unconfirmed, and keeps it as another app", async () => {
    const started = server.consent.start("Claude", "https://claude-login.example/callback");
    const token = await server.lifterToken();
    const details = ConsentDetails.parse(
      await (await fetch(`${server.served.url}/oauth/consent/${started.id}`, { headers: bearer(token) })).json(),
    );
    expect(details).toMatchObject({ client_name: "Claude", client_verified: false });
    await server.decide(token, { authorization_id: started.id, approve: true, scopes: ["training:read"] });
    const [row] = await server.database.deps.db
      .select()
      .from(aiConnections)
      .where(eq(aiConnections.oauthClientId, started.clientId));
    expect(row?.client).toBe("other");
  });

  it("names Cursor by its new name, Grok Build, when it returns to cursor.com", async () => {
    const started = server.consent.start("Cursor", "https://www.cursor.com/agents/mcp/oauth/callback");
    const response = await fetch(`${server.served.url}/oauth/consent/${started.id}`, {
      headers: bearer(await server.lifterToken()),
    });
    expect(ConsentDetails.parse(await response.json())).toMatchObject({
      client_name: "Grok Build",
      client_verified: true,
    });
  });

  it("asks a lifter with no profile yet to set up the app first, and grants nothing", async () => {
    const started = server.consent.start("ChatGPT");
    const token = await server.issuer.sign({ sub: randomUUID() });
    const details = ConsentDetails.parse(
      await (await fetch(`${server.served.url}/oauth/consent/${started.id}`, { headers: bearer(token) })).json(),
    );
    expect(details.needs_profile).toBe(true);
    const approve = { authorization_id: started.id, approve: true, scopes: ["training:read"] };
    expect((await server.decide(token, approve)).status).toBe(409);
    expect(started.pending.decided).toBeNull();
  });
});

describe("Gemini and Grok", () => {
  it.each([
    ["Gemini", "https://oauth-redirect.googleusercontent.com/r/user_bound_custom-mcp-1a2b3c", "gemini"],
    ["Grok", "https://grok.com/connectors-oauth-exchange-code/", "cursor"],
  ])("knows %s by where it returns, whatever name it registers", async (name, redirectUri, client) => {
    const started = server.consent.start("mcp-client", redirectUri);
    const token = await server.lifterToken();
    const response = await fetch(`${server.served.url}/oauth/consent/${started.id}`, { headers: bearer(token) });
    expect(ConsentDetails.parse(await response.json())).toMatchObject({ client_name: name, client_verified: true });
    await server.decide(token, { authorization_id: started.id, approve: true, scopes: ["training:read"] });
    const rows = await server.database.deps.db
      .select({ client: aiConnections.client, displayName: aiConnections.displayName })
      .from(aiConnections)
      .where(eq(aiConnections.oauthClientId, started.clientId));
    expect(rows).toEqual([{ client, displayName: name }]);
  });

  it.each([
    ["Gemini", "https://oauth-redirect.googleusercontent.com/r/some-other-project"],
    ["Gemini", "https://oauth-redirect.googleusercontent.com.example/r/user_bound_custom-mcp-1"],
    ["Gemini", "https://example.com/r/user_bound_custom-mcp-1"],
    ["Grok", "https://grok.com.example/connectors-oauth-exchange-code/"],
  ])("leaves an app that only calls itself %s unconfirmed when it returns to %s", async (name, redirectUri) => {
    const started = server.consent.start(name, redirectUri);
    const response = await fetch(`${server.served.url}/oauth/consent/${started.id}`, {
      headers: bearer(await server.lifterToken()),
    });
    expect(ConsentDetails.parse(await response.json())).toMatchObject({ client_name: name, client_verified: false });
  });
});

describe("the lifter's decision", () => {
  it("keeps the granted scopes on the AI's connection before approving, and sends the browser back", async () => {
    const started = server.consent.start("Claude");
    const scopes = ["training:read", "program:propose"];
    const response = await server.decide(await server.lifterToken(), {
      authorization_id: started.id,
      approve: true,
      scopes,
    });
    expect(ConsentRedirect.parse(await response.json()).redirect_url).toContain("code=");
    const [row] = await server.database.deps.db
      .select()
      .from(aiConnections)
      .where(eq(aiConnections.oauthClientId, started.clientId));
    expect(row).toMatchObject({
      athleteId: athleteIdForUser(server.sam),
      displayName: "Claude",
      client: "claude",
      scopes,
      postsToHome: false,
    });
  });

  it("denies without making a connection", async () => {
    const started = server.consent.start("Cursor");
    const response = await server.decide(await server.lifterToken(), {
      authorization_id: started.id,
      approve: false,
      scopes: [],
    });
    expect(ConsentRedirect.parse(await response.json()).redirect_url).toContain("error=access_denied");
    const rows = await server.database.deps.db
      .select()
      .from(aiConnections)
      .where(eq(aiConnections.oauthClientId, started.clientId));
    expect(rows).toEqual([]);
  });

  it("refuses an approval without training:read, and a decision from an AI's token", async () => {
    const started = server.consent.start("Gemini");
    const without = { authorization_id: started.id, approve: true, scopes: ["health:read"] };
    expect((await server.decide(await server.lifterToken(), without)).status).toBe(400);
    const aiToken = await server.issuer.sign({ sub: server.sam, clientId: started.clientId });
    const approve = { authorization_id: started.id, approve: true, scopes: ["training:read"] };
    expect((await server.decide(aiToken, approve)).status).toBe(401);
    expect((await fetch(`${server.served.url}/oauth/consent/${started.id}`, { headers: bearer(aiToken) })).status).toBe(
      401,
    );
  });
});

describe("where the browser is sent back", () => {
  it("allows https, loopback and an app's own scheme, never a scheme that runs script in the page", () => {
    const safe = ["https://claude.ai/api/mcp/auth_callback?code=a", "http://127.0.0.1:3118/callback", "cursor://x/y"];
    const unsafe = [
      ["javascript", "alert(1)"].join(":"),
      "data:text/html,<script>1</script>",
      "http://evil.example/cb",
      "nope",
    ];
    expect(safe.map(isSafeRedirect)).toEqual([true, true, true]);
    expect(unsafe.map(isSafeRedirect)).toEqual([false, false, false, false]);
  });
});

describe("the Home box on the consent page", () => {
  it("turns the Home switch on when the lifter keeps Post findings to your Home ticked", async () => {
    const started = server.consent.start("Claude");
    await server.decide(await server.lifterToken(), {
      authorization_id: started.id,
      approve: true,
      scopes: ["training:read", "home:write"],
    });
    const [row] = await server.database.deps.db
      .select()
      .from(aiConnections)
      .where(eq(aiConnections.oauthClientId, started.clientId));
    expect(row?.postsToHome).toBe(true);
  });
});
