// Who is asking. Every service function takes the database and the signed-in
// caller first, and reads or writes only that athlete's rows (RFC 0010, part 3).
import type { Actor } from "@topset/schema/attribution.ts";
import { Scope } from "@topset/schema/audit.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Database } from "../db/client.ts";

export interface Deps {
  readonly db: Database;
  /** The clock. Tests pin it so "this week" means the same week on every run. */
  readonly now: () => Date;
}

/** An AI client the lifter connected, and what they let it do. */
export interface Connection {
  /** "Claude". Shown in attributions and returned by get_athlete. */
  readonly name: string;
  readonly scopes: readonly Scope[];
  readonly autoAccept: "off" | "session_adjustments";
}

export interface Caller {
  readonly athleteId: AthleteID;
  /** Written into created_by and updated_by. */
  readonly actor: Actor;
  /** null: the lifter in the app, who may do everything. */
  readonly connection: Connection | null;
}

/** The lifter, acting in the app. */
export function userCaller(athleteId: AthleteID): Caller {
  return { athleteId, actor: { kind: "user", connection_id: null, name: "You" }, connection: null };
}

/** Whether the caller may use a scope. The lifter always may. */
export function hasScope(caller: Caller, scope: Scope): boolean {
  return caller.connection === null || caller.connection.scopes.includes(scope);
}

/** Every scope there is, as the lifter holds them. */
export const ALL_SCOPES: readonly Scope[] = Scope.options;
