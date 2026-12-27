// Starting a challenge: it invites friends and waits 3 days. The same people
// run one of each kind at a time, and a lifter is in at most 3 leagues.
import { eq } from "drizzle-orm";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { bingoCard } from "@topset/training/bingo.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { INVITE_DAYS, spanOf } from "./friendChallengeDates.ts";
import { duelRefusal, duelStarts } from "./friendDuelStarts.ts";
import { groupGoal } from "./friendMilesGoal.ts";
import { optionProblem, optionsOf } from "./friendChallengeOptions.ts";
import { datesProblem } from "./friendChallengePicked.ts";
import { rematchProblem } from "./friendChallengeRematch.ts";
import { LEAGUES_MAX, alreadyRunning, leaguesOf, todayOf } from "./friendChallengeRunning.ts";
import { friendIdsOf } from "./friendships.ts";
import { writeMeta } from "./rows.ts";

const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });
const invalid = (message: string): Failure => failure("invalid_input", { message, fix: "Send a whole ChallengeSpec." });

/** How many friends each kind takes. */
const PAIR = { min: 1, max: 1 };
const GROUP = { min: 2, max: 11 };
const RUN = { min: 1, max: 29 };
/** With one friend or several. */
const RIVALS = { min: 1, max: 9 };
const GAMES = { ball: RIVALS, bingo: RIVALS, sun: RIVALS, relay: RIVALS, match: RIVALS };
const FEATS = {
  push_ups: RIVALS,
  most_reps: RIVALS,
  deck: RIVALS,
  hang: RIVALS,
  fastest_mile: RIVALS,
  first_miles: RIVALS,
};
const RACES = { week: RIVALS, duel: RIVALS, miles: RIVALS, minutes: RIVALS, ...GAMES, ...FEATS };
const FRIENDS = { ...RACES, both: PAIR, league: GROUP, goal: GROUP, miles_goal: RUN, miles_race: RUN };

function shapeProblem(spec: ChallengeSpec): Failure | null {
  const { min, max } = FRIENDS[spec.kind];
  if (spec.friend_ids.length < min || spec.friend_ids.length > max) {
    return invalid(max === 1 ? "This kind is with one friend." : `This kind takes ${min} to ${max} friends.`);
  }
  if (spec.kind === "duel" && (spec.exercise_id === null || (spec.weeks === null && spec.starts !== "dates"))) {
    return invalid("A challenge on one lift needs the lift, and 4 or 8 weeks or its dates.");
  }
  return optionProblem(spec);
}

/** Why the spec can't start, or null. */
async function startProblem(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  const today = await todayOf(deps, caller);
  const problem = shapeProblem(spec) ?? datesProblem(spec, today);
  if (problem !== null) {
    return problem;
  }
  if (new Set([caller.athleteId, ...spec.friend_ids]).size !== spec.friend_ids.length + 1) {
    return invalid("Name each friend once, and not yourself.");
  }
  const friends = await friendIdsOf(deps, caller);
  if (spec.friend_ids.some((id) => !friends.includes(id))) {
    return failure("not_found", {
      message: "You can only challenge friends.",
      fix: "Add them with their friend link first.",
    });
  }
  const asked = { friends: spec.friend_ids, kind: spec.kind, except: spec.id, span: spanOf(spec, today) };
  if ((spec.friend_ids.length === 1 || spec.kind in RACES) && (await alreadyRunning(deps, caller, asked))) {
    return refused("You already have one of these on those days.", "Pick other dates, or another kind.");
  }
  return (await kindProblem(deps, caller, spec)) ?? rematchProblem(deps, caller, spec);
}

/** The league limit and a duel's lift. */
async function kindProblem(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  if (spec.kind === "league" && (await leaguesOf(deps, caller)) >= LEAGUES_MAX) {
    return refused(`You're in ${LEAGUES_MAX} races already.`, "Leave one to start another.");
  }
  const onLift = spec.kind === "duel" || spec.kind === "most_reps";
  if (onLift && exerciseById(spec.exercise_id ?? "")?.tracking !== "weight_reps") {
    return refused(
      "A challenge on one lift needs weight and reps.",
      "Pick a barbell, dumbbell, machine or cable lift.",
    );
  }
  if (spec.kind === "duel") {
    // Checked before anyone is asked, not only when they say yes.
    const startsOn = spanOf(spec, await todayOf(deps, caller)).from;
    const duel = { exerciseId: spec.exercise_id ?? "", startsOn, others: spec.friend_ids };
    return duelRefusal(await duelStarts(deps, caller, duel));
  }
  return null;
}

/** Invites the friends. Sending the same id again changes nothing. */
export async function startChallenge(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  const [existing] = await deps.db.select({ id: challenges.id }).from(challenges).where(eq(challenges.id, spec.id));
  if (existing !== undefined) {
    return null;
  }
  const problem = await startProblem(deps, caller, spec);
  if (problem !== null) {
    return problem;
  }
  const today = await todayOf(deps, caller);
  const { from: startsOn, to: endsOn } = spanOf(spec, today);
  const meta = writeMeta(caller, deps.now());
  await deps.db.transaction(async (tx) => {
    await tx.insert(challenges).values({
      ...meta,
      id: spec.id,
      kind: spec.kind,
      startsOn,
      endsOn,
      starts: spec.starts,
      daysFixed: spec.starts === "dates" && startsOn < today,
      invitedUntil: new Date(deps.now().getTime() + INVITE_DAYS * 86_400_000),
      rematchOf: spec.rematch_of,
      ...optionsOf(spec),
      ...(spec.kind === "miles_goal" && {
        goalM: spec.goal_m ?? (await groupGoal(deps, caller, { friendIds: spec.friend_ids, startsOn })),
      }),
      even: spec.kind === "miles" && spec.even,
      headStart: spec.kind === "miles" && spec.head_start,
      playingFor: spec.playing_for,
      card: spec.kind === "bingo" ? bingoCard(spec.id) : null,
      several: spec.kind in RACES && spec.friend_ids.length > 1,
    });
    await tx
      .insert(challengeMembers)
      .values([
        { ...meta, challengeId: spec.id, state: "joined", joinedAt: deps.now() },
        ...spec.friend_ids.map((id) => ({ ...meta, athleteId: id, challengeId: spec.id, state: "invited" as const })),
      ]);
  });
  return null;
}
