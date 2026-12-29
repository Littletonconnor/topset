// Everything a lifter's challenges are read from, loaded once: the challenges
// with their people, and everyone's training. Reading also begins a challenge everyone
// has answered, freezes each week's
// plan once the week starts and stores any result now due, so scores never
// wait on a scheduled job.
import { challengePlans } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { beginDue, isWaiting } from "./friendChallengeBegin.ts";
import { loadChallengeWorld, planKey } from "./friendChallengeLoad.ts";
import type { ChallengeWorld, ResultRow } from "./friendChallengeLoad.ts";
import type { View } from "./friendChallengePast.ts";
import { finishDue } from "./friendChallengeResults.ts";
import { plansToFreeze } from "./friendChallengePlans.ts";
import { membersOf } from "./friendChallengeStanding.ts";
import { loadLifters } from "./friendLoad.ts";
import { keptApartFrom } from "./friendBlocks.ts";
import { friendIdsOf } from "./friendships.ts";
import { localDate } from "./periods.ts";
import { writeMeta } from "./rows.ts";

/** Workouts' times go back as far as the longest challenge, 12 weeks. */
const TIMES_DAYS = 84;

/** Freezes this week's plans where a week has started, and returns the plans with them. */
async function freezePlans(deps: Deps, caller: Caller, view: Omit<View, "today" | "now">): Promise<ChallengeWorld> {
  const fresh = view.world.challenges
    .filter((c) => c.pausedBy === null && !isWaiting(c))
    .flatMap((challenge) => {
      const pairs = membersOf(view.world, challenge).flatMap((member) => {
        const lifter = view.lifters.get(member.athleteId);
        return lifter === undefined ? [] : [{ member, lifter }];
      });
      return plansToFreeze(view.world, challenge, pairs).map((plan) =>
        Object.assign(plan, { challengeId: challenge.id }),
      );
    });
  if (fresh.length === 0) {
    return view.world;
  }
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(challengePlans)
    .values(fresh.map((plan) => ({ ...meta, ...plan })))
    .onConflictDoNothing();
  const plans = new Map(view.world.plans);
  for (const plan of fresh) {
    plans.set(planKey(plan.athleteId, plan.challengeId, plan.weekOf), { days: plan.planned, sets: plan.plannedSets });
  }
  return { ...view.world, plans };
}

export async function challengeView(deps: Deps, caller: Caller): Promise<{ view: View; results: ResultRow[] }> {
  const [found, friendIds, apart] = await Promise.all([
    loadChallengeWorld(deps, caller),
    friendIdsOf(deps, caller),
    keptApartFrom(deps, caller),
  ]);
  const loaded = (await beginDue(deps, caller, found)) ? await loadChallengeWorld(deps, caller) : found;
  const others = [...new Set(loaded.members.map((m) => m.athleteId))].filter((id) => id !== caller.athleteId);
  const scope = { friendIds: others, appOnly: true, recentDays: TIMES_DAYS };
  const lifters = new Map((await loadLifters(deps, caller, scope)).map((lifter) => [lifter.id, lifter]));
  const friends = new Set(friendIds);
  const world = await freezePlans(deps, caller, { caller, world: loaded, friends, apart, lifters });
  const results = await finishDue(deps, caller, { world, lifters });
  const today = lifters.get(caller.athleteId)?.today ?? localDate(deps.now(), "UTC");
  return { view: { caller, world, friends, apart, lifters, today, now: deps.now() }, results };
}
