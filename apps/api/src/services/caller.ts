// Who is asking. Every service function takes the database and the signed-in
// caller first, and reads or writes only that athlete's rows (RFC 0010, part 3).
import type { Actor } from "@topset/schema/attribution.ts";
import { Scope } from "@topset/schema/audit.ts";
import type { AthleteID, ConnectionID } from "@topset/schema/ids.ts";
import type { WeightUnit } from "@topset/schema/primitives.ts";
import type { Database } from "../db/client.ts";

export interface Deps {
  readonly db: Database;
  /** The clock. Tests pin it. */
  readonly now: () => Date;
}

/** The AI connection a call came through, and what the lifter granted it. */
export interface Connection {
  readonly connectionId: ConnectionID;
  /** "Claude". Used in every attribution. */
  readonly name: string;
  /** Which app it is, from a fixed list. The one name for it a log may carry. */
  readonly client?: "claude" | "chatgpt" | "gemini" | "cursor" | "other";
  readonly scopes: readonly Scope[];
  readonly autoAccept: "off" | "session_adjustments";
  /** Off: reports show in the chat only and nothing is saved. */
  readonly saveReports: boolean;
}

export interface Caller {
  readonly athleteId: AthleteID;
  /** Written into created_by and updated_by. */
  readonly actor: Actor;
  /** null for the lifter in the app, who has every scope. */
  readonly connection: Connection | null;
  /**
   * Set only when the server names this athlete as one of Topset's developers
   * (DEVELOPER_ATHLETE_IDS). Developer tools, such as list_feedback, read
   * across lifters; nothing else does.
   */
  readonly developer?: true;
  /**
   * The email they sign in with, lower case, read from their token. Supabase issues no token before an
   * email is confirmed, so it can be matched to someone named by email. Never logged.
   */
  readonly email?: string;
  /** The lifter's weight unit, when sign-in read it along with the connection; lifterUnits reads it otherwise. */
  readonly units?: WeightUnit;
}

export const ALL_SCOPES: readonly Scope[] = Scope.options;

/** The lifter, acting in the app. */
export function userCaller(athleteId: AthleteID): Caller {
  return { athleteId, actor: { kind: "user", connection_id: null, name: "You" }, connection: null };
}

/** An AI, acting through one of the lifter's connections. */
export function aiCaller(athleteId: AthleteID, connection: Connection): Caller {
  const actor: Actor = { kind: "ai", connection_id: connection.connectionId, name: connection.name };
  return { athleteId, actor, connection };
}

export function hasScope(caller: Caller, scope: Scope): boolean {
  return caller.connection === null || caller.connection.scopes.includes(scope);
}

/** The system: progression, expiry, auto-accept. */
export const SYSTEM_ACTOR: Actor = { kind: "system", connection_id: null, name: "Topset" };

/** The connection a write comes through. Only AI connections write through tools. */
export function writer(caller: Caller): ConnectionID {
  const id = caller.actor.connection_id;
  if (caller.actor.kind !== "ai" || id === null) {
    throw new Error("AI writes need an AI caller with a connection");
  }
  return id;
}
