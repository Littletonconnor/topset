// Topset's consent page, server side. An AI app's sign-in reaches Supabase,
// which sends the browser to /oauth/consent with an authorization id. The
// lifter, signed in on that page, picks what the AI may do; this service keeps
// that choice on the AI's connection and only then tells Supabase to approve,
// so a token Supabase issues always has a connection behind it (RFC 0010, part 4).
import { and, eq, isNull } from "drizzle-orm";
import type { Scope } from "@topset/schema/audit.ts";
import { ConnectionID } from "@topset/schema/ids.ts";
import type { ConsentDecision, ConsentDetails, ConsentRedirect } from "@topset/schema/oauth.ts";
import { z } from "zod";
import { athletes } from "../db/athletes.ts";
import { aiConnections } from "../db/connections.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import { writeMeta } from "./rows.ts";

/** Supabase Auth's consent endpoints, called with the lifter's own token. Tests pass a fake. */
export interface ConsentApi {
  readonly details: (userToken: string, authorizationId: string) => Promise<unknown>;
  readonly decide: (userToken: string, authorizationId: string, action: "approve" | "deny") => Promise<unknown>;
}

const Pending = z.object({
  client: z.object({ id: z.string().min(1), name: z.string() }),
  redirect_uri: z.string(),
});
/**
 * Where the browser may be sent back to: an https page, a loopback address
 * (desktop apps and CLIs listen there), or an app's own scheme such as cursor:.
 * Never a scheme that runs in this page, like javascript: or data:.
 */
const SCRIPT_SCHEMES = new Set(["javascript", "data", "vbscript", "blob", "file", "about"]);
const LOOPBACK = new Set(["localhost", "127.0.0.1", "[::1]"]);

export function isSafeRedirect(value: string): boolean {
  const url = URL.parse(value);
  if (url === null || SCRIPT_SCHEMES.has(url.protocol.slice(0, -1))) {
    return false;
  }
  return url.protocol !== "http:" || LOOPBACK.has(url.hostname);
}

const Decided = z.object({ redirect_url: z.url().refine(isSafeRedirect) });

type Client = "claude" | "chatgpt" | "gemini" | "cursor" | "other";

/**
 * Known AI apps, recognised by where they ask Supabase to send the lifter
 * back. Anyone can register a client with any name, so the name alone never
 * earns a brand: a client called "Claude" whose redirect is elsewhere shows
 * its own name, marked as unconfirmed.
 */
const KNOWN: readonly { readonly origins: readonly string[]; readonly client: Client; readonly name: string }[] = [
  { origins: ["https://claude.ai", "https://claude.com"], client: "claude", name: "Claude" },
  { origins: ["https://chatgpt.com", "https://chat.openai.com"], client: "chatgpt", name: "ChatGPT" },
  { origins: ["https://gemini.google.com"], client: "gemini", name: "Gemini" },
  // Cursor is now Grok Build: its web agents return to cursor.com, older desktop builds to a cursor:// link.
  {
    origins: ["https://www.cursor.com", "https://cursor.com", "cursor://anysphere.cursor-retrieval"],
    client: "cursor",
    name: "Grok Build",
  },
];

function originOf(uri: string): string | null {
  try {
    const url = new URL(uri);
    // Custom schemes have no web origin; compare scheme and host instead.
    return url.origin === "null" ? `${url.protocol}//${url.host}` : url.origin;
  } catch {
    return null;
  }
}

export interface ClientIdentity {
  readonly client: Client;
  /** "Claude" for a recognised app; otherwise the name the app gave itself, trimmed to fit. */
  readonly name: string;
  /** Whether the redirect proved which app this is. */
  readonly verified: boolean;
}

export function clientOf(registeredName: string, redirectUri: string): ClientIdentity {
  const origin = originOf(redirectUri);
  const known = KNOWN.find((entry) => origin !== null && entry.origins.includes(origin));
  if (known !== undefined) {
    return { client: known.client, name: known.name, verified: true };
  }
  const own = registeredName.trim().slice(0, 40);
  return { client: "other", name: own === "" ? "An AI app" : own, verified: false };
}

const gone = (): Failure =>
  failure("not_found", {
    message: "This sign-in has expired or was already answered.",
    fix: "Start connecting again from your AI app.",
  });

async function hasProfile(deps: Deps, caller: Caller): Promise<boolean> {
  const found = await deps.db
    .select({ id: athletes.id })
    .from(athletes)
    .where(and(eq(athletes.id, caller.athleteId), isNull(athletes.deletedAt)));
  return found.length === 1;
}

export interface ConsentRequest {
  readonly api: ConsentApi;
  readonly userToken: string;
  readonly email: string | null;
  readonly authorizationId: string;
}

/** Who is asking. Already approved: where to send the browser. No profile yet: say so before anything is granted. */
export async function consentDetails(
  deps: Deps,
  caller: Caller,
  request: ConsentRequest,
): Promise<ConsentDetails | Failure> {
  const answer = await request.api.details(request.userToken, request.authorizationId);
  const decided = Decided.safeParse(answer);
  const pending = Pending.safeParse(answer);
  if (!pending.success && !decided.success) {
    return gone();
  }
  const identity = pending.success ? clientOf(pending.data.client.name, pending.data.redirect_uri) : null;
  return {
    client_name: identity?.name ?? "Your AI",
    client_verified: identity?.verified ?? false,
    email: request.email,
    redirect_url: decided.success && !pending.success ? decided.data.redirect_url : null,
    needs_profile: !(await hasProfile(deps, caller)),
  };
}

/** Keeps the grant on the AI's connection, made on first approval and reopened if it was revoked. */
async function saveGrant(
  deps: Deps,
  caller: Caller,
  grant: { readonly clientId: string; readonly identity: ClientIdentity; readonly scopes: readonly Scope[] },
) {
  const meta = writeMeta(caller, deps.now());
  const { client, name } = grant.identity;
  const scopes = [...new Set(grant.scopes)];
  // The Home box on the consent page sets the switch the lifter can change later in the app.
  const postsToHome = scopes.includes("home:write");
  await deps.db
    .insert(aiConnections)
    .values({
      id: newId("con", ConnectionID),
      ...meta,
      client,
      displayName: name,
      oauthClientId: grant.clientId,
      scopes,
      postsToHome,
    })
    .onConflictDoUpdate({
      target: [aiConnections.athleteId, aiConnections.oauthClientId],
      set: { scopes, postsToHome, revokedAt: null, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
}

/** Approves with the chosen scopes, or denies; either way, where the browser goes next. */
export async function decideConsent(
  deps: Deps,
  caller: Caller,
  request: Omit<ConsentRequest, "authorizationId" | "email"> & { readonly decision: ConsentDecision },
): Promise<ConsentRedirect | Failure> {
  const { api, userToken, decision } = request;
  if (decision.approve) {
    const pending = Pending.safeParse(await api.details(userToken, decision.authorization_id));
    if (!pending.success) {
      return gone();
    }
    if (!(await hasProfile(deps, caller))) {
      return failure("not_allowed", {
        message: "There is no Topset profile for this account yet.",
        fix: "Open Topset on your iPhone, sign in with this account, then connect your AI again.",
      });
    }
    const { client, redirect_uri: redirectUri } = pending.data;
    const identity = clientOf(client.name, redirectUri);
    await saveGrant(deps, caller, { clientId: client.id, identity, scopes: decision.scopes });
  }
  const decided = Decided.safeParse(
    await api.decide(userToken, decision.authorization_id, decision.approve ? "approve" : "deny"),
  );
  return decided.success ? { redirect_url: decided.data.redirect_url } : gone();
}
