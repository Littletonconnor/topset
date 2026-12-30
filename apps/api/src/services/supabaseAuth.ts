// The one module that calls Supabase Auth over the network: its published
// signing keys, the consent endpoints the consent page's decisions go to,
// removing a user when they delete their account, and finding or making the
// demo lifters' users.
import type { ConsentApi } from "./consent.ts";
import type { SignInRemover } from "./deleteAccount.ts";
import type { KeySource } from "./supabaseTokens.ts";
import { SupabaseUnreachable } from "./unreachable.ts";

const TIMEOUT_MS = 5000;

/** Asks Supabase Auth. No answer, or one that says Supabase itself is failing, throws SupabaseUnreachable. */
async function ask(what: string, url: string, init: RequestInit = {}): Promise<Response> {
  let response: Response;
  try {
    response = await fetch(url, { ...init, signal: AbortSignal.timeout(TIMEOUT_MS) });
  } catch (error) {
    throw new SupabaseUnreachable(what, { cause: error });
  }
  if (response.status >= 500) {
    throw new SupabaseUnreachable(what);
  }
  return response;
}

/** The project's JSON Web Key Set, which signs every token. */
export function publishedKeys(issuer: string): KeySource {
  return async () => {
    const response = await ask("the sign-in keys", `${issuer}/.well-known/jwks.json`);
    if (!response.ok) {
      throw new Error(`Supabase's JWKS answered ${response.status}`);
    }
    return response.json();
  };
}

/** Supabase Auth's consent endpoints, called with the lifter's token and the project's publishable key. */
export function supabaseConsentApi(issuer: string, publishableKey: string): ConsentApi {
  const call = async (userToken: string, path: string, body?: unknown): Promise<unknown> => {
    const response = await ask("the consent page", `${issuer}/oauth/authorizations/${path}`, {
      method: body === undefined ? "GET" : "POST",
      headers: { apikey: publishableKey, authorization: `Bearer ${userToken}`, "content-type": "application/json" },
      body: body === undefined ? null : JSON.stringify(body),
    });
    // A refusal (expired, already answered) reads as "gone" to the caller; it has nothing else to act on.
    return response.ok ? response.json() : null;
  };
  return {
    details: async (userToken, id) => call(userToken, encodeURIComponent(id)),
    decide: async (userToken, id, action) => call(userToken, `${encodeURIComponent(id)}/consent`, { action }),
  };
}

/**
 * Supabase Auth's admin endpoint that removes a user, which also ends every
 * session and OAuth grant they hold. Called with the project's secret key,
 * which never leaves the server.
 */
export function supabaseSignInRemover(issuer: string, secretKey: string): SignInRemover {
  return async (userId) => {
    const response = await fetch(`${issuer}/admin/users/${encodeURIComponent(userId)}`, {
      method: "DELETE",
      headers: { apikey: secretKey },
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    // Already gone counts as removed: deleting the account can be sent again.
    if (response.ok || response.status === 404) {
      return;
    }
    throw new Error(`Supabase's admin users endpoint answered ${response.status}`);
  };
}

/** Finds the Supabase user with an email, or makes one, and returns their id. */
export type UserFinder = (email: string) => Promise<string>;

/** A field of a JSON object, or undefined for anything else. */
function field(value: unknown, key: string): unknown {
  return typeof value === "object" && value !== null ? Object.entries(value).find(([k]) => k === key)?.[1] : undefined;
}

/** The id of a user Supabase answered with. */
function idOfUser(user: unknown): string {
  const id = field(user, "id");
  if (typeof id !== "string") {
    throw new TypeError("Supabase's admin users endpoint answered without a user id");
  }
  return id;
}

/**
 * Supabase Auth's admin users endpoints, for the demo lifters' seed: finds a
 * user by email, or makes one with the email already confirmed, so the first
 * email code signs straight in. Called with the project's secret key.
 */
export function supabaseUserFinder(issuer: string, secretKey: string): UserFinder {
  const headers = { apikey: secretKey, "content-type": "application/json" };
  return async (email) => {
    const listed = await fetch(`${issuer}/admin/users?page=1&per_page=1000`, {
      headers,
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!listed.ok) {
      throw new Error(`Supabase's admin users endpoint answered ${listed.status}`);
    }
    const page: unknown = await listed.json();
    const users = field(page, "users");
    const list: readonly unknown[] = Array.isArray(users) ? users : [];
    const found = list.find((user) => String(field(user, "email")).toLowerCase() === email);
    if (found !== undefined) {
      return idOfUser(found);
    }
    const created = await fetch(`${issuer}/admin/users`, {
      method: "POST",
      headers,
      body: JSON.stringify({ email, email_confirm: true }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!created.ok) {
      throw new Error(`Supabase's admin users endpoint answered ${created.status} creating a user`);
    }
    const made: unknown = await created.json();
    return idOfUser(made);
  };
}

/** Sets a Supabase user's password, for the directory reviewers' account. */
export type PasswordSetter = (userId: string, password: string) => Promise<void>;

/** Supabase Auth's admin user update, called with the project's secret key. */
export function supabasePasswordSetter(issuer: string, secretKey: string): PasswordSetter {
  return async (userId, password) => {
    const response = await fetch(`${issuer}/admin/users/${encodeURIComponent(userId)}`, {
      method: "PUT",
      headers: { apikey: secretKey, "content-type": "application/json" },
      body: JSON.stringify({ password }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!response.ok) {
      throw new Error(`Supabase's admin users endpoint answered ${response.status} setting a password`);
    }
  };
}
