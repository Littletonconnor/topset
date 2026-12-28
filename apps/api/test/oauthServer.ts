// The API served with Supabase sign-in against a fake Supabase project, for
// the OAuth tests: Sam has a profile, and helpers make the calls an AI app,
// the consent page and the phone make.
import { randomUUID } from "node:crypto";
import { expect } from "vitest";
import { athleteIdForUser } from "../src/services/auth.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { MCP_INITIALIZE } from "./sweepRoutes.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { fakeConsentApi, fakeIssuer, ISSUER, PUBLIC_URL } from "./supabaseIssuer.ts";
import type { FakeIssuer } from "./supabaseIssuer.ts";

export const bearer = (token: string) => ({ authorization: `Bearer ${token}`, "content-type": "application/json" });

export interface OAuthServer {
  readonly database: TestDatabase;
  readonly served: Served;
  readonly issuer: FakeIssuer;
  readonly consent: ReturnType<typeof fakeConsentApi>;
  /** Sam's Supabase user id; Sam has the week3 profile. */
  readonly sam: string;
  readonly lifterToken: (sub?: string) => Promise<string>;
  /** A JSON-RPC call to the MCP endpoint, answered as JSON. */
  readonly mcp: (token: string, method: string) => Promise<Response>;
  /** The consent page's decision. */
  readonly decide: (token: string, body: object) => Promise<Response>;
  /** An AI app's sign-in, approved by Sam with these scopes; returns the client id its tokens carry. */
  readonly connect: (clientName: string, scopes: readonly string[]) => Promise<string>;
  readonly close: () => Promise<void>;
}

export async function startOAuthServer(): Promise<OAuthServer> {
  const database = await createTestDatabase();
  const sam = randomUUID();
  await seedWeek3(database.deps, { id: athleteIdForUser(sam), name: "Sam" });
  const issuer = await fakeIssuer();
  const consent = fakeConsentApi();
  const served = await serveApp(database.deps, undefined, {
    signIn: { mode: "supabase", verify: supabaseVerifier({ issuer: ISSUER, keys: issuer.keys }) },
    oauth: {
      publicUrl: PUBLIC_URL,
      issuer: ISSUER,
      publishableKey: "sb_publishable_test",
      appleSignIn: true,
      consentApi: consent,
    },
  });
  const lifterToken = async (sub: string = sam) => issuer.sign({ sub, email: "sam@example.com" });
  const decide = async (token: string, body: object) =>
    fetch(`${served.url}/oauth/consent`, { method: "POST", headers: bearer(token), body: JSON.stringify(body) });
  return {
    database,
    served,
    issuer,
    consent,
    sam,
    lifterToken,
    decide,
    mcp: async (token, method) =>
      fetch(`${served.url}/v1`, {
        method: "POST",
        headers: { ...bearer(token), accept: "application/json, text/event-stream" },
        body: JSON.stringify(method === "initialize" ? MCP_INITIALIZE : { jsonrpc: "2.0", id: 2, method, params: {} }),
      }),
    connect: async (clientName, scopes) => {
      const started = consent.start(clientName);
      const response = await decide(await lifterToken(), { authorization_id: started.id, approve: true, scopes });
      expect(response.status).toBe(200);
      return started.clientId;
    },
    close: async () => {
      await served.close();
      await database.drop();
    },
  };
}
