// Turns a bearer token into the signed-in caller. In production every token
// comes from Supabase Auth (RFC 0010, part 4): one the app or the consent page
// holds signs in as the lifter; one an AI app got through Supabase's OAuth
// server carries its client's id and signs in as that AI's connection, with
// the scopes the lifter granted on Topset's consent page. The local "dev"
// mode trusts `dev_<athlete id>` instead, and the config refuses it in production.
import { and, eq, isNull } from "drizzle-orm";
import { AthleteID } from "@topset/schema/ids.ts";
import { athletes } from "../db/athletes.ts";
import { aiConnections } from "../db/connections.ts";
import { settings } from "../db/settings.ts";
import { addToEvent } from "../requestEvent.ts";
import { aiCaller, userCaller } from "./caller.ts";
import type { Caller, Deps } from "./caller.ts";
import { connectionOf } from "./connections.ts";
import { decodeBase32, encodeBase32 } from "./ids.ts";
import type { TokenClaims, TokenVerifier } from "./supabaseTokens.ts";

/** How tokens are checked: the dev shortcut, or Supabase Auth's signed tokens. */
export type SignIn = { readonly mode: "dev" } | { readonly mode: "supabase"; readonly verify: TokenVerifier };

const DEV_PREFIX = "dev_";

/** The bearer token that signs in as an athlete in dev mode. */
export const devToken = (athleteId: AthleteID): string => `${DEV_PREFIX}${athleteId}`;

/**
 * The athlete id of a Supabase user: their UUID's 128 bits in the ULID
 * alphabet. Fixed for the account's life, so the phone, the consent page and
 * every AI connection agree on it without a lookup.
 */
export function athleteIdForUser(userId: string): AthleteID {
  const bits = BigInt(`0x${userId.replaceAll("-", "")}`);
  return AthleteID.parse(`ath_${encodeBase32(bits, 26)}`);
}

/**
 * The Supabase user an athlete id was made from, the inverse of
 * athleteIdForUser. Null for an id no user maps to, such as a seeded one.
 */
export function userIdForAthlete(athleteId: AthleteID): string | null {
  const bits = decodeBase32(athleteId.slice("ath_".length));
  if (bits === null || bits >= 1n << 128n) {
    return null;
  }
  const hex = bits.toString(16).padStart(32, "0");
  return [hex.slice(0, 8), hex.slice(8, 12), hex.slice(12, 16), hex.slice(16, 20), hex.slice(20)].join("-");
}

async function devCaller(deps: Deps, token: string): Promise<Caller | null> {
  if (!token.startsWith(DEV_PREFIX)) {
    return null;
  }
  const parsed = AthleteID.safeParse(token.slice(DEV_PREFIX.length));
  if (!parsed.success) {
    return null;
  }
  const found = await deps.db
    .select({ id: athletes.id })
    .from(athletes)
    .where(and(eq(athletes.id, parsed.data), isNull(athletes.deletedAt)));
  // The lifter. The MCP endpoint turns this into the "Dev" connection (services/connections.ts).
  return found.length === 1 ? userCaller(parsed.data) : null;
}

/** An AI's token: the connection the lifter approved for its client, unless revoked since. */
async function connectionFor(deps: Deps, claims: TokenClaims & { clientId: string }): Promise<Caller | null> {
  const athleteId = athleteIdForUser(claims.sub);
  const [row] = await deps.db
    .select({ connection: aiConnections, units: settings.units })
    .from(aiConnections)
    // Every tool call needs the lifter's unit too: read here, it costs no trip of its own.
    .leftJoin(settings, and(eq(settings.athleteId, aiConnections.athleteId), isNull(settings.deletedAt)))
    .where(
      and(
        eq(aiConnections.athleteId, athleteId),
        eq(aiConnections.oauthClientId, claims.clientId),
        isNull(aiConnections.revokedAt),
      ),
    );
  if (row === undefined) {
    addToEvent({ sign_in_refusal: "not_connected" });
    return null;
  }
  return { ...aiCaller(athleteId, connectionOf(row.connection)), units: row.units ?? "lb" };
}

/** The claims of a valid Supabase token, or null. The consent page needs the user's id and email. */
export async function claimsForToken(signIn: SignIn, token: string): Promise<TokenClaims | null> {
  return signIn.mode === "supabase" ? signIn.verify(token) : null;
}

/** The caller a token signs in as, or null for no one. */
export async function callerForToken(deps: Deps, signIn: SignIn, token: string): Promise<Caller | null> {
  if (signIn.mode === "dev") {
    return devCaller(deps, token);
  }
  const claims = await signIn.verify(token);
  if (claims === null) {
    return null;
  }
  const { clientId } = claims;
  const caller =
    clientId === null ? userCaller(athleteIdForUser(claims.sub)) : await connectionFor(deps, { ...claims, clientId });
  return caller === null || claims.email === null ? caller : { ...caller, email: claims.email.toLowerCase() };
}
