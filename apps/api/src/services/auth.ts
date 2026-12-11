// Turns a bearer token into the signed-in caller. Supabase-issued tokens come
// with the auth spike (RFC 0010, parts 4 and 5); until then only the local
// "dev" mode signs anyone in, and the config refuses it in production.
import { and, eq, isNull } from "drizzle-orm";
import { AthleteID } from "@topset/schema/ids.ts";
import type { AuthMode } from "../config/env.ts";
import { athletes } from "../db/athletes.ts";
import { ALL_SCOPES, type Caller, type Deps, userCaller } from "./caller.ts";

const DEV_PREFIX = "dev_";

/** The bearer token that signs in as an athlete when AUTH_MODE is dev. */
export const devToken = (athleteId: AthleteID): string => `${DEV_PREFIX}${athleteId}`;

async function devCaller(deps: Deps, token: string): Promise<Caller | null> {
  if (!token.startsWith(DEV_PREFIX)) return null;
  const parsed = AthleteID.safeParse(token.slice(DEV_PREFIX.length));
  if (!parsed.success) return null;
  const found = await deps.db
    .select({ id: athletes.id })
    .from(athletes)
    .where(and(eq(athletes.id, parsed.data), isNull(athletes.deletedAt)));
  if (found.length !== 1) return null;
  // A dev token stands in for an AI connection with every scope, so every tool can be tried locally.
  return { ...userCaller(parsed.data), connection: { name: "Dev", scopes: ALL_SCOPES, autoAccept: "off" } };
}

/** The caller a token signs in as, or null for no one. */
export async function callerForToken(deps: Deps, auth: { mode: AuthMode; token: string }): Promise<Caller | null> {
  return auth.mode === "dev" ? devCaller(deps, auth.token) : null;
}
