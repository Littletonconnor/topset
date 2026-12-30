// Checks a Supabase Auth access token without asking Supabase: its signature
// against the project's published keys (ES256), its issuer and its expiry.
// The keys are fetched once, before the server listens (src/server.ts), and
// again only when a token names a key not seen yet, at most once a minute, so
// a rotated key is picked up within a minute. While Supabase can't be reached,
// a token whose key isn't known is neither good nor bad: the check throws, so
// the phone and an AI try again instead of asking the lifter to sign in.
import { webcrypto } from "node:crypto";
import { z } from "zod";
import { silentLogger } from "../log.ts";
import type { Logger } from "../log.ts";
import { addToEvent } from "../requestEvent.ts";
import { hasPassword } from "./reviewEmail.ts";
import { SupabaseUnreachable } from "./unreachable.ts";

/** What the API reads from a verified token. */
export interface TokenClaims {
  /** The Supabase user's id, a UUID. */
  readonly sub: string;
  /** Set only on tokens an AI app got through Supabase's OAuth server: the id of the client it registered. */
  readonly clientId: string | null;
  readonly email: string | null;
}

export type TokenVerifier = (token: string) => Promise<TokenClaims | null>;

/** A verifier that can fetch its keys before the first token arrives. */
export type SupabaseVerifier = TokenVerifier & { readonly fetchKeys: () => Promise<void> };

/** Fetches the project's JSON Web Key Set. Tests pass their own. */
export type KeySource = () => Promise<unknown>;

const Jwk = z.looseObject({
  kid: z.string(),
  kty: z.literal("EC"),
  crv: z.literal("P-256"),
  x: z.string(),
  y: z.string(),
});
const Jwks = z.object({ keys: z.array(z.unknown()) });
const Header = z.object({ alg: z.literal("ES256"), kid: z.string() });
const Claims = z.object({
  iss: z.string(),
  sub: z.uuid(),
  exp: z.number(),
  role: z.literal("authenticated"),
  client_id: z.string().min(1).optional(),
  email: z.string().optional(),
  /** How the user signed in: "otp" for an emailed code, "oauth" for Apple, "password". */
  amr: z.array(z.object({ method: z.string() })).optional(),
});

const REFETCH_AFTER_MS = 60_000;
/** After a fetch that failed: soon, because nobody with an unknown key gets in until one works. */
const RETRY_AFTER_MS = 5000;
const ES256 = { name: "ECDSA", namedCurve: "P-256" } as const;

function part(segment: string | undefined): unknown {
  try {
    return JSON.parse(Buffer.from(segment ?? "", "base64url").toString("utf8"));
  } catch {
    return null;
  }
}

async function importKeys(source: unknown): Promise<Map<string, webcrypto.CryptoKey>> {
  const usable = Jwks.parse(source).keys.flatMap((candidate) => {
    const jwk = Jwk.safeParse(candidate);
    return jwk.success ? [jwk.data] : [];
  });
  const imported = await Promise.all(
    usable.map(async ({ kid, kty, crv, x, y }) => {
      const key = await webcrypto.subtle.importKey("jwk", { kty, crv, x, y }, ES256, false, ["verify"]);
      return [kid, key] as const;
    }),
  );
  return new Map(imported);
}

/**
 * The project's keys, cached; refetched when a token names an unknown key, at
 * most once a minute. Requests that arrive during a fetch wait for it: an app
 * opening just after a deploy sends several at once, and each needs the keys.
 */
function keyCache(source: KeySource, now: () => number, logger: Logger) {
  let keys = new Map<string, webcrypto.CryptoKey>();
  let fetchedAt = Number.NEGATIVE_INFINITY;
  let fetching: Promise<void> | null = null;
  let failed = false;
  // If Supabase can't be reached, the keys already known go on working.
  const refetch = async (): Promise<void> => {
    try {
      keys = await importKeys(await source());
      failed = false;
    } catch (error) {
      failed = true;
      logger.log("error", "sign-in keys not fetched", { err: error });
    } finally {
      fetching = null;
    }
  };
  const keyFor = async (kid: string): Promise<webcrypto.CryptoKey | undefined> => {
    if (!keys.has(kid)) {
      if (fetching === null && now() - fetchedAt >= (failed ? RETRY_AFTER_MS : REFETCH_AFTER_MS)) {
        fetchedAt = now();
        fetching = refetch();
      }
      await fetching;
    }
    const key = keys.get(kid);
    if (key === undefined && failed) {
      throw new SupabaseUnreachable("the sign-in keys");
    }
    return key;
  };
  /** The first fetch, before any token needs it. One that fails leaves the first token free to try again at once. */
  const fetchKeys = async (): Promise<void> => {
    fetchedAt = now();
    fetching = refetch();
    await fetching;
    if (keys.size === 0) {
      fetchedAt = Number.NEGATIVE_INFINITY;
    }
  };
  return { keyFor, fetchKeys };
}

/** Why a token signs in no one, or null. */
function refusalOf({ iss, exp, amr = [], email }: z.infer<typeof Claims>, issuer: string, now: number) {
  if (iss !== issuer) {
    return "wrong_issuer";
  }
  if (exp <= now) {
    return "expired";
  }
  // Supabase lets a password be set on any account, by someone who may not own the address; Topset never asks for one.
  return amr.some(({ method }) => method === "password") && !hasPassword(email) ? "password" : null;
}

/** The parts of a well-formed, unexpired token from this issuer, before its signature is checked. */
function decode(token: string, issuer: string, now: number) {
  const [head, body, signature, extra] = token.split(".");
  const header = Header.safeParse(part(head));
  const claims = Claims.safeParse(part(body));
  if (extra !== undefined || signature === undefined || !header.success || !claims.success) {
    addToEvent({ sign_in_refusal: "malformed" });
    return null;
  }
  const refusal = refusalOf(claims.data, issuer, now);
  if (refusal !== null) {
    addToEvent({ sign_in_refusal: refusal });
    return null;
  }
  const { sub, client_id: clientId, email } = claims.data;
  return {
    kid: header.data.kid,
    signature: Buffer.from(signature, "base64url"),
    signed: Buffer.from(`${head}.${body}`),
    claims: { sub, clientId: clientId ?? null, email: email ?? null } satisfies TokenClaims,
  };
}

export interface VerifierOptions {
  /** https://<ref>.supabase.co/auth/v1, the `iss` every token must carry. */
  readonly issuer: string;
  readonly keys: KeySource;
  /** Seconds since the epoch. Tests pin it. */
  readonly now?: () => number;
  /** Told when the keys can't be fetched: until they can, no token signed with a new key can be checked. */
  readonly logger?: Logger;
}

/**
 * Verifies Supabase access tokens: ES256 signature, issuer, expiry, a signed-in user. Anything else is null.
 * Throws SupabaseUnreachable when the token's key isn't known and Supabase can't be asked for it.
 */
export function supabaseVerifier(options: VerifierOptions): SupabaseVerifier {
  const now = options.now ?? (() => Date.now() / 1000);
  const { keyFor, fetchKeys } = keyCache(options.keys, () => now() * 1000, options.logger ?? silentLogger);
  const verify: TokenVerifier = async (token) => {
    const decoded = decode(token, options.issuer, now());
    if (decoded === null) {
      return null;
    }
    const key = await keyFor(decoded.kid);
    const valid =
      key !== undefined &&
      (await webcrypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, key, decoded.signature, decoded.signed));
    if (!valid) {
      addToEvent({ sign_in_refusal: key === undefined ? "unknown_signer" : "bad_signature" });
      return null;
    }
    return decoded.claims;
  };
  return Object.assign(verify, { fetchKeys });
}
