// A stand-in for the Supabase project, for tests: its own ES256 signing key,
// tokens signed the way Supabase Auth signs them, and consent endpoints that
// remember what was decided. Nothing here reaches the network.
import { randomUUID, webcrypto } from "node:crypto";
import type { ConsentApi } from "../src/services/consent.ts";
import type { KeySource } from "../src/services/supabaseTokens.ts";

export const ISSUER = "https://abcdefghijklmnopqrst.supabase.co/auth/v1";
export const PUBLIC_URL = "https://mcp.topset.test";

const ES256 = { name: "ECDSA", namedCurve: "P-256" } as const;
const encode = (value: unknown): string => Buffer.from(JSON.stringify(value)).toString("base64url");

export interface TokenOptions {
  readonly sub: string;
  readonly clientId?: string;
  readonly email?: string;
  /** How the user signed in, such as "otp", "oauth" or "password". */
  readonly method?: string;
  /** Seconds from now; negative for an expired token. */
  readonly expiresIn?: number;
  readonly iss?: string;
  readonly kid?: string;
}

export interface FakeIssuer {
  readonly keys: KeySource;
  /** How many times the key set was fetched. */
  readonly fetches: () => number;
  readonly sign: (options: TokenOptions) => Promise<string>;
}

export async function fakeIssuer(kid = "key-1"): Promise<FakeIssuer> {
  const pair = await webcrypto.subtle.generateKey(ES256, true, ["sign", "verify"]);
  const jwk = await webcrypto.subtle.exportKey("jwk", pair.publicKey);
  let fetched = 0;
  return {
    keys: () => {
      fetched += 1;
      const keys = [
        { ...jwk, kid, alg: "ES256", use: "sig" },
        { kty: "oct", kid: "legacy", k: "c2VjcmV0" },
      ];
      return Promise.resolve({ keys });
    },
    fetches: () => fetched,
    sign: async (options) => {
      const header = encode({ alg: "ES256", kid: options.kid ?? kid, typ: "JWT" });
      const claims = encode({
        iss: options.iss ?? ISSUER,
        sub: options.sub,
        aud: "authenticated",
        role: "authenticated",
        exp: Math.floor(Date.now() / 1000) + (options.expiresIn ?? 3600),
        ...(options.clientId === undefined ? {} : { client_id: options.clientId }),
        ...(options.email === undefined ? {} : { email: options.email }),
        ...(options.method === undefined ? {} : { amr: [{ method: options.method, timestamp: 1_765_000_000 }] }),
      });
      const signature = await webcrypto.subtle.sign(
        { name: "ECDSA", hash: "SHA-256" },
        pair.privateKey,
        Buffer.from(`${header}.${claims}`),
      );
      return `${header}.${claims}.${Buffer.from(signature).toString("base64url")}`;
    },
  };
}

export interface PendingSignIn {
  readonly client: { readonly id: string; readonly name: string };
  /** Where the AI app asked to be sent back; Topset recognises known apps by it. */
  readonly redirectUri: string;
  decided: "approve" | "deny" | null;
}

/** What Supabase answers for a sign-in: who asks while it is pending, where to go once decided. */
function detailsOf(entry: PendingSignIn | undefined, id: string): unknown {
  if (entry === undefined) {
    return null;
  }
  return entry.decided === null
    ? { authorization_id: id, redirect_uri: entry.redirectUri, client: entry.client, scope: "openid email" }
    : { redirect_url: "https://claude.ai/callback?code=already" };
}

/** Supabase's consent endpoints over an in-memory list of pending sign-ins. */
export function fakeConsentApi(): ConsentApi & {
  readonly start: (
    clientName: string,
    redirectUri?: string,
  ) => { id: string; clientId: string; pending: PendingSignIn };
} {
  const pending = new Map<string, PendingSignIn>();
  return {
    start: (clientName, redirectUri = "https://claude.ai/api/mcp/auth_callback") => {
      const id = randomUUID();
      const clientId = randomUUID();
      const entry: PendingSignIn = { client: { id: clientId, name: clientName }, redirectUri, decided: null };
      pending.set(id, entry);
      return { id, clientId, pending: entry };
    },
    details: (_token, id) => Promise.resolve(detailsOf(pending.get(id), id)),
    decide: (_token, id, action) => {
      const entry = pending.get(id);
      if (entry === undefined || entry.decided !== null) {
        return Promise.resolve(null);
      }
      entry.decided = action;
      const query = action === "approve" ? "code=abc" : "error=access_denied";
      return Promise.resolve({ redirect_url: `https://claude.ai/callback?${query}` });
    },
  };
}
