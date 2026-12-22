// Starting a challenge (RFC 0030, parts 6 and 10): it invites friends and
// waits 3 days; two people run one of each kind at a time, a lifter is in at
// most 3 leagues, and a duel's starts are its best max in the 12 weeks before.
import { and, eq, gte, inArray, isNull, ne } from "drizzle-orm";
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import type { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { qualifyingBest } from "@topset/training/challengeScore.ts";
import { addDays, daysBetween } from "@topset/training/weeks.ts";
import { athletes } from "../db/athletes.ts";
import { challengeMembers, challenges } from "../db/challenges.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { INVITE_DAYS, firstDay, lastDay } from "./friendChallengeDates.ts";
import { GAIN_DAYS, levelOf } from "./friendFigures.ts";
import { loadLifters } from "./friendLoad.ts";
import { groupGoal } from "./friendMilesGoal.ts";
import { rematchProblem } from "./friendChallengeRematch.ts";
import { friendIdsOf } from "./friendships.ts";
import { localDate } from "./periods.ts";
import { writeMeta } from "./rows.ts";

export const LEAGUES_MAX = 3;
/** A duel lift must have been logged this often in the last 8 weeks by both. */
const DUEL_MIN_SESSIONS = 3;
const DUEL_RECENT_DAYS = 56;
const DUEL_START_RPE = 8;

const refused = (message: string, fix: string): Failure => failure("not_allowed", { message, fix });
const invalid = (message: string): Failure => failure("invalid_input", { message, fix: "Send a whole ChallengeSpec." });

export async function todayOf(deps: Deps, caller: Caller): Promise<string> {
  const [row] = await deps.db.select({ tz: athletes.tz }).from(athletes).where(eq(athletes.id, caller.athleteId));
  return localDate(deps.now(), row?.tz ?? "UTC");
}

/** How many friends each kind takes. */
const PAIR = { min: 1, max: 1 };
const GROUP = { min: 2, max: 11 };
const RUN = { min: 1, max: 29 };
const PAIRS = { week: PAIR, duel: PAIR, miles: PAIR, both: PAIR };
const FRIENDS = { ...PAIRS, league: GROUP, goal: GROUP, miles_goal: RUN, miles_race: RUN };

function shapeProblem(spec: ChallengeSpec): Failure | null {
  const { min, max } = FRIENDS[spec.kind];
  if (spec.friend_ids.length < min || spec.friend_ids.length > max) {
    return invalid(max === 1 ? "This kind is with one friend." : `This kind takes ${min} to ${max} friends.`);
  }
  if (spec.kind === "duel" && (spec.exercise_id === null || spec.weeks === null)) {
    return invalid("A duel needs a lift and 4 or 8 weeks.");
  }
  return null;
}

/** A running challenge, or an invite not yet run out, of this kind between the caller and the friend, other than `except`. */
export async function alreadyRunning(
  deps: Deps,
  caller: Caller,
  pair: { friend: AthleteID; kind: ChallengeSpec["kind"]; except: ChallengeID },
): Promise<boolean> {
  const today = await todayOf(deps, caller);
  const live = (id: AthleteID) =>
    deps.db
      .select({ id: challenges.id, state: challengeMembers.state, until: challenges.invitedUntil })
      .from(challengeMembers)
      .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
      .where(
        and(
          eq(challengeMembers.athleteId, id),
          inArray(challengeMembers.state, ["invited", "joined"]),
          eq(challenges.kind, pair.kind),
          ne(challenges.id, pair.except),
          isNull(challenges.pausedBy),
          gte(challenges.endsOn, today),
        ),
      );
  const [mine, theirs] = await Promise.all([live(caller.athleteId), live(pair.friend)]);
  const joined = new Map(mine.map((row) => [row.id, row.state === "joined"]));
  // An invite still waiting blocks a second one; once it runs out, only a challenge both joined does.
  return theirs.some(
    (row) => joined.has(row.id) && ((row.state === "joined" && joined.get(row.id) === true) || row.until > deps.now()),
  );
}

export async function leaguesOf(deps: Deps, caller: Caller): Promise<number> {
  const today = await todayOf(deps, caller);
  const rows = await deps.db
    .select({ id: challenges.id })
    .from(challengeMembers)
    .innerJoin(challenges, eq(challenges.id, challengeMembers.challengeId))
    .where(
      and(
        eq(challengeMembers.athleteId, caller.athleteId),
        eq(challengeMembers.state, "joined"),
        eq(challenges.kind, "league"),
        isNull(challenges.pausedBy),
        gte(challenges.endsOn, today),
      ),
    );
  return rows.length;
}

/** Why the spec can't start, or null. */
async function startProblem(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  const problem = shapeProblem(spec);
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
  const [friend] = spec.friend_ids;
  const pair = { friend: friend ?? caller.athleteId, kind: spec.kind, except: spec.id };
  if (spec.friend_ids.length === 1 && (await alreadyRunning(deps, caller, pair))) {
    return refused("You already have one of these going.", "Finish it, or pick another kind.");
  }
  return (await kindProblem(deps, caller, spec)) ?? rematchProblem(deps, caller, spec);
}

/** The league limit and a duel's lift. */
async function kindProblem(deps: Deps, caller: Caller, spec: ChallengeSpec): Promise<Failure | null> {
  if (spec.kind === "league" && (await leaguesOf(deps, caller)) >= LEAGUES_MAX) {
    return refused(`You're in ${LEAGUES_MAX} races already.`, "Leave one to start another.");
  }
  if (spec.kind === "duel" && exerciseById(spec.exercise_id ?? "")?.tracking !== "weight_reps") {
    return refused("Duels are on lifts with weight and reps.", "Pick a barbell, dumbbell, machine or cable lift.");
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
  const startsOn = firstDay(spec.kind, spec.starts, today);
  const meta = writeMeta(caller, deps.now());
  await deps.db.transaction(async (tx) => {
    await tx.insert(challenges).values({
      ...meta,
      id: spec.id,
      kind: spec.kind,
      exerciseId: spec.kind === "duel" ? spec.exercise_id : null,
      startsOn,
      endsOn: lastDay(spec.kind, startsOn, spec.weeks),
      starts: spec.starts,
      invitedUntil: new Date(deps.now().getTime() + INVITE_DAYS * 86_400_000),
      rematchOf: spec.rematch_of,
      goalM:
        spec.kind === "miles_goal"
          ? (spec.goal_m ?? (await groupGoal(deps, caller, { friendIds: spec.friend_ids, startsOn })))
          : null,
      even: spec.kind === "miles" && spec.even,
    });
    await tx
      .insert(challengeMembers)
      .values([
        { ...meta, challengeId: spec.id, state: "joined" },
        ...spec.friend_ids.map((id) => ({ ...meta, athleteId: id, challengeId: spec.id, state: "invited" as const })),
      ]);
  });
  return null;
}

/** Each side's start in a duel: best est. max in the 12 weeks before, level and months logged. */
export async function duelStarts(
  deps: Deps,
  caller: Caller,
  challenge: { exerciseId: string; startsOn: string; other: AthleteID },
) {
  const lifters = await loadLifters(deps, caller, { friendIds: [challenge.other], appOnly: true });
  return lifters.map((lifter) => {
    const exposures = lifter.history.get(challenge.exerciseId) ?? [];
    const before = exposures.filter(
      (e) => e.local_date < challenge.startsOn && e.local_date >= addDays(challenge.startsOn, -GAIN_DAYS),
    );
    const recent = exposures.filter((e) => e.local_date >= addDays(lifter.today, -DUEL_RECENT_DAYS));
    const first = exposures[0]?.local_date ?? lifter.today;
    return {
      athleteId: lifter.id,
      startLb: recent.length >= DUEL_MIN_SESSIONS ? qualifyingBest(before, DUEL_START_RPE) : null,
      level: levelOf(lifter, challenge.exerciseId),
      monthsLogged: Math.floor(daysBetween(first, lifter.today) / 30),
    };
  });
}
