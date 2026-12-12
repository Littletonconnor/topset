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

const Pending = z.object({ client: z.object({ id: z.string().min(1), name: z.string() }) });
const Decided = z.object({ redirect_url: z.url() });

type Client = "claude" | "chatgpt" | "gemini" | "cursor" | "other";

const KNOWN: readonly { readonly pattern: RegExp; readonly client: Client; readonly name: string }[] = [
  { pattern: /claude|anthropic/i, client: "claude", name: "Claude" },
  { pattern: /chatgpt|openai/i, client: "chatgpt", name: "ChatGPT" },
  { pattern: /gemini|google/i, client: "gemini", name: "Gemini" },
  { pattern: /cursor/i, client: "cursor", name: "Cursor" },
];

/** "Claude" for any of Anthropic's registered names; otherwise the app's own name, trimmed to fit. */
export function clientOf(registeredName: string): { readonly client: Client; readonly name: string } {
  const known = KNOWN.find((entry) => entry.pattern.test(registeredName));
  const own = registeredName.trim().slice(0, 40);
  return known ?? { client: "other", name: own === "" ? "AI app" : own };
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
  return {
    client_name: pending.success ? clientOf(pending.data.client.name).name : "Your AI",
    email: request.email,
    redirect_url: decided.success && !pending.success ? decided.data.redirect_url : null,
    needs_profile: !(await hasProfile(deps, caller)),
  };
}

/** Keeps the grant on the AI's connection, made on first approval and reopened if it was revoked. */
async function saveGrant(
  deps: Deps,
  caller: Caller,
  grant: { readonly clientId: string; readonly registeredName: string; readonly scopes: readonly Scope[] },
) {
  const meta = writeMeta(caller, deps.now());
  const { client, name } = clientOf(grant.registeredName);
  const scopes = [...new Set(grant.scopes)];
  await deps.db
    .insert(aiConnections)
    .values({
      id: newId("con", ConnectionID),
      ...meta,
      client,
      displayName: name,
      oauthClientId: grant.clientId,
      scopes,
    })
    .onConflictDoUpdate({
      target: [aiConnections.athleteId, aiConnections.oauthClientId],
      set: { scopes, revokedAt: null, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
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
    const { client } = pending.data;
    await saveGrant(deps, caller, { clientId: client.id, registeredName: client.name, scopes: decision.scopes });
  }
  const decided = Decided.safeParse(
    await api.decide(userToken, decision.authorization_id, decision.approve ? "approve" : "deny"),
  );
  return decided.success ? { redirect_url: decided.data.redirect_url } : gone();
}
