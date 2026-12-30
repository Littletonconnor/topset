// The phone opens a lift no lighter than a harder version of it shows the
// lifter can do (push press from overhead press). An AI reads the same weight.
import type { Prescription } from "@topset/schema/program.ts";
import { HARDER_LIFTS, startFromHarder, TRIED_SESSIONS } from "@topset/training/progression/harderLift.ts";
import type { NextTargetResult } from "@topset/training/progression/types.ts";
import type { GymInput } from "@topset/training/types.ts";
import { exerciseById } from "./catalog.ts";
import { liftGym } from "./liftGym.ts";
import type { SlotContext } from "./programSlots.ts";

/** The rule set the load, on a day at full weight: not the lifter, their AI, a percent of a max or a deload. */
function isRulesOwn(result: NextTargetResult, slot: Prescription): boolean {
  const isPlanned = result.decision === "first_time" && result.load_lb !== null;
  return (
    result.rule_applied === "double" && result.decision !== "deload" && slot.target.kind !== "pct_e1rm" && !isPlanned
  );
}

/** The parts of a slot's context the harder lifts are read from. */
export interface HarderLiftContext extends Pick<SlotContext, "lifts" | "today"> {
  readonly setup: { readonly gym: GymInput };
}

/** The slot's next target, at the harder lift's load when that is heavier. */
export function withHarderLift(
  result: NextTargetResult,
  slot: Prescription,
  context: HarderLiftContext,
): NextTargetResult {
  const ids = HARDER_LIFTS[slot.exercise_id];
  const exercise = exerciseById(slot.exercise_id);
  if (ids === undefined || exercise === undefined || slot.reps === null || !isRulesOwn(result, slot)) {
    return result;
  }
  const own = context.lifts.get(slot.exercise_id) ?? [];
  const start = startFromHarder(
    {
      load_lb: result.load_lb,
      tried: own.slice(-TRIED_SESSIONS).map((day) => day.top_set?.load_lb ?? 0),
      harder: ids.flatMap((id) => {
        const last = context.lifts.get(id)?.at(-1);
        return last === undefined
          ? []
          : [{ name: exerciseById(id)?.name ?? id, local_date: last.local_date, sets: last.sets }];
      }),
      target: { reps: slot.reps, rpe_max: slot.rpe?.max ?? 9 },
      today: context.today,
    },
    { loading_type: exercise.loading_type, gym: liftGym(slot.exercise_id, context.setup.gym, context.lifts) },
  );
  return start === null
    ? result
    : {
        ...result,
        load_lb: start.load_lb,
        reps: slot.reps,
        because: start.because,
        first_sets: undefined,
        one_more: undefined,
      };
}
