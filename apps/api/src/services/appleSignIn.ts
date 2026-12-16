// Ends Topset's Sign in with Apple grant when a lifter deletes their account,
// as Apple asks of every app that offers it. The phone sends a fresh
// authorization code from Apple; this trades it for a token and revokes it.
// The one module that calls Apple over the network.

import { z } from "zod";

const TOKEN_URL = "https://appleid.apple.com/auth/token";
const REVOKE_URL = "https://appleid.apple.com/auth/revoke";
const AUDIENCE = "https://appleid.apple.com";
const TIMEOUT_MS = 5000;
/** Apple accepts a client secret for up to six months; each one here lives five minutes. */
const SECRET_SECONDS = 300;

/** The Sign in with Apple key from Apple Developer › Keys, and the app it signs in for. */
export interface AppleKey {
  readonly teamId: string;
  readonly keyId: string;
  /** The .p8 file's text: -----BEGIN PRIVATE KEY----- … */
  readonly privateKey: string;
  /** The app's bundle id, app.topset.Topset. */
  readonly clientId: string;
}

/** What Apple's token endpoint answers; only the tokens matter here. */
const AppleTokens = z.object({ refresh_token: z.string().optional(), access_token: z.string().optional() });

/** Revokes the grant behind one authorization code. Throws when Apple refuses. */
export type AppleRevoker = (authorizationCode: string) => Promise<void>;

type Fetch = (input: string, init: RequestInit) => Promise<Response>;

const base64url = (bytes: Uint8Array): string => Buffer.from(bytes).toString("base64url");
const encodeJson = (value: unknown): string => base64url(new TextEncoder().encode(JSON.stringify(value)));

/** The PEM body of a .p8 key as DER bytes. */
function pemBytes(pem: string): Uint8Array {
  const body = pem.replaceAll(/-----(BEGIN|END) PRIVATE KEY-----/g, "").replaceAll(/\s+/g, "");
  return new Uint8Array(Buffer.from(body, "base64"));
}

/** The ES256 JSON Web Token Apple takes as a client secret. */
export async function appleClientSecret(key: AppleKey, now: Date): Promise<string> {
  const issued = Math.floor(now.getTime() / 1000);
  const header = encodeJson({ alg: "ES256", kid: key.keyId });
  const claims = encodeJson({
    iss: key.teamId,
    iat: issued,
    exp: issued + SECRET_SECONDS,
    aud: AUDIENCE,
    sub: key.clientId,
  });
  const signingKey = await crypto.subtle.importKey(
    "pkcs8",
    pemBytes(key.privateKey),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const signed = `${header}.${claims}`;
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    signingKey,
    new TextEncoder().encode(signed),
  );
  return `${signed}.${base64url(new Uint8Array(signature))}`;
}

async function post(send: Fetch, url: string, form: Record<string, string>): Promise<Response> {
  return send(url, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(form).toString(),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  });
}

/**
 * Trades the code for Apple's tokens, then revokes the refresh token, which
 * ends the grant: the lifter's Apple ID no longer lists Topset.
 */
export function appleRevoker(key: AppleKey, now: () => Date, send: Fetch = fetch): AppleRevoker {
  return async (authorizationCode) => {
    const secret = await appleClientSecret(key, now());
    const client = { client_id: key.clientId, client_secret: secret };
    const exchanged = await post(send, TOKEN_URL, {
      ...client,
      code: authorizationCode,
      grant_type: "authorization_code",
    });
    if (!exchanged.ok) {
      throw new Error(`Apple's token endpoint answered ${exchanged.status}`);
    }
    const tokens = AppleTokens.parse(await exchanged.json());
    const [token, hint] =
      tokens.refresh_token === undefined
        ? [tokens.access_token ?? "", "access_token"]
        : [tokens.refresh_token, "refresh_token"];
    if (token === "") {
      throw new Error("Apple's token endpoint returned no token");
    }
    const revoked = await post(send, REVOKE_URL, { ...client, token, token_type_hint: hint });
    if (!revoked.ok) {
      throw new Error(`Apple's revoke endpoint answered ${revoked.status}`);
    }
  };
}
