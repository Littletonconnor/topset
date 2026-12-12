// The one module that calls Supabase Auth over the network: its published
// signing keys, and the consent endpoints the consent page's decisions go to.
import type { ConsentApi } from "./consent.ts";
import type { KeySource } from "./supabaseTokens.ts";

const TIMEOUT_MS = 5000;

/** The project's JSON Web Key Set, which signs every token. */
export function publishedKeys(issuer: string): KeySource {
  return async () => {
    const response = await fetch(`${issuer}/.well-known/jwks.json`, { signal: AbortSignal.timeout(TIMEOUT_MS) });
    if (!response.ok) {
      throw new Error(`Supabase's JWKS answered ${response.status}`);
    }
    return response.json();
  };
}

/** Supabase Auth's consent endpoints, called with the lifter's token and the project's publishable key. */
export function supabaseConsentApi(issuer: string, publishableKey: string): ConsentApi {
  const call = async (userToken: string, path: string, body?: unknown): Promise<unknown> => {
    const response = await fetch(`${issuer}/oauth/authorizations/${path}`, {
      method: body === undefined ? "GET" : "POST",
      headers: { apikey: publishableKey, authorization: `Bearer ${userToken}`, "content-type": "application/json" },
      body: body === undefined ? null : JSON.stringify(body),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    // A refusal (expired, already answered) reads as "gone" to the caller; it has nothing else to act on.
    return response.ok ? response.json() : null;
  };
  return {
    details: async (userToken, id) => call(userToken, encodeURIComponent(id)),
    decide: async (userToken, id, action) => call(userToken, `${encodeURIComponent(id)}/consent`, { action }),
  };
}
