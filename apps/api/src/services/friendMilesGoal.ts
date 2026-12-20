// The miles goal Topset suggests when its maker leaves the distance blank
// (RFC 0030, part 10): everyone's distance in the calendar month before it starts,
// plus 5%, in the reader's unit.
import type { AthleteID } from "@topset/schema/ids.ts";
import { metresIn, suggestedGoal } from "@topset/training/milesScore.ts";
import { displayUnit } from "@topset/training/units.ts";
import { addDays } from "@topset/training/weeks.ts";
import type { Caller, Deps } from "./caller.ts";
import { loadLifters } from "./friendLoad.ts";

/** The suggested goal in metres for the caller and these friends, starting on `startsOn`. */
export async function groupGoal(
  deps: Deps,
  caller: Caller,
  group: { friendIds: readonly AthleteID[]; startsOn: string },
): Promise<number> {
  const lifters = await loadLifters(deps, caller, { friendIds: group.friendIds, appOnly: true });
  const lastDay = addDays(`${group.startsOn.slice(0, 7)}-01`, -1);
  const lastMonth = { from: `${lastDay.slice(0, 7)}-01`, to: lastDay };
  const metres = lifters.reduce((sum, lifter) => sum + metresIn(lifter.runs, lastMonth), 0);
  return suggestedGoal(metres, lifters.length, displayUnit() === "kg" ? "km" : "mi");
}
