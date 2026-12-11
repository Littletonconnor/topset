// Who is asking. Every service function takes the database and the signed-in
// caller first, and reads or writes only that athlete's rows (RFC 0010, part 3).
import type { Actor } from "@topset/schema/attribution.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import type { Database } from "../db/client.ts";

export interface Deps {
  readonly db: Database;
}

export interface Caller {
  readonly athleteId: AthleteID;
  /** Written into created_by and updated_by. */
  readonly actor: Actor;
}

/** The lifter, acting in the app. */
export function userCaller(athleteId: AthleteID): Caller {
  return { athleteId, actor: { kind: "user", connection_id: null, name: "You" } };
}
