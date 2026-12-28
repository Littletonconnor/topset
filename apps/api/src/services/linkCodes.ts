// The codes in Topset's links. The phone makes the one for a program or a
// workout, so a new link first checks that no other lifter's has it.
import { and, eq, ne } from "drizzle-orm";
import { friendLinks } from "../db/friends.ts";
import { programLinks } from "../db/programPeople.ts";
import { linkPictures, workoutLinks } from "../db/sharedLinks.ts";
import type { Caller, Deps } from "./caller.ts";

/** Whether someone else's link or picture already has this code. */
export async function isTaken(deps: Deps, caller: Caller, code: string): Promise<boolean> {
  const others = await Promise.all(
    [workoutLinks, linkPictures, friendLinks, programLinks].map(async (table) =>
      deps.db
        .select({ code: table.code })
        .from(table)
        .where(and(eq(table.code, code), ne(table.athleteId, caller.athleteId))),
    ),
  );
  return others.some((rows) => rows.length > 0);
}
