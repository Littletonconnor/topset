// What decides a race on lifting: a week goes to whoever did more of their own
// planned sets, with nothing for sets past the plan, and a lift to the biggest
// gain in est. max, whatever pace the older app shows beside it.
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { describe, expect, it } from "vitest";
import type { Period } from "../src/services/friendChallengeDates.ts";
import type { ChallengeRow, FrozenPlan, MemberRow } from "../src/services/friendChallengeLoad.ts";
import { planKey } from "../src/services/friendChallengeLoad.ts";
import { outcomesOf } from "../src/services/friendChallengeResults.ts";
import { memberScore } from "../src/services/friendChallengeScores.ts";
import { plansToFreeze } from "../src/services/friendChallengePlans.ts";
import type { Lifter } from "../src/services/friendFigures.ts";
import { newId } from "../src/services/ids.ts";

const author = { kind: "user", connection_id: null, name: "" } as const;
const meta = {
  createdAt: new Date(0),
  createdBy: author,
  updatedAt: new Date(0),
  updatedBy: author,
  deletedAt: null,
  rev: 1,
};
const week: Period = { kind: "week", from: "2026-12-14", to: "2026-12-20" };
const athleteId = newId("ath", AthleteID);
const challenge: ChallengeRow = {
  ...meta,
  id: newId("chl", ChallengeID),
  athleteId,
  kind: "week",
  exerciseId: null,
  startsOn: week.from,
  endsOn: week.to,
  rematchOf: null,
  goalM: null,
  target: null,
  loadLb: null,
  even: false,
  headStart: false,
  playingFor: null,
  card: null,
  several: false,
  invitedUntil: new Date("2026-12-17T00:00:00Z"),
  begunAt: new Date("2026-12-14T00:00:00Z"),
  daysFixed: false,
  pausedBy: null,
  starts: "now",
};
const member: MemberRow = {
  ...meta,
  athleteId,
  challengeId: challenge.id,
  state: "joined",
  leftOn: null,
  joinedAt: null,
  usualM: null,
  startLb: null,
  level: null,
  monthsLogged: null,
  paused: false,
};

/** A lifter with no program who trains 3 days a week, with these sets on these days. */
const lifter = (sets: Record<string, number>): Lifter => ({
  id: athleteId,
  athlete: { display_name: "Ana", sex: null, birth_year: null, bodyweight_lb: null },
  today: "2026-12-18",
  history: new Map(),
  lifts: new Map(),
  days: Object.keys(sets),
  liftDays: Object.keys(sets),
  liftSets: new Map(Object.entries(sets)),
  moved: [],
  runs: [],
  cardio: [],
  efforts: () => [],
  bests: () => new Map(),
  unloadedReps: () => null,
  planned: null,
  plan: { active: null, usualDays: 3 },
  recent: [],
});

const score = (sets: Record<string, number>, frozen?: FrozenPlan) => {
  const plans = new Map(frozen === undefined ? [] : [[planKey(athleteId, challenge.id, week.from), frozen]]);
  const world = { challenges: [], members: [], people: new Map(), plans, results: [], plays: [] };
  return memberScore({ world, challenge, period: week }, member, lifter(sets));
};

describe("a week between two", () => {
  it("counts sets against the lifter's usual workout when they have no program", () => {
    // The middle one of 12, 14 and 20 sets, three days a week.
    const before = { "2026-12-02": 12, "2026-12-04": 20, "2026-12-08": 14 };
    expect(score({ ...before, "2026-12-15": 10.4 })).toMatchObject({ sets: 10, plannedSets: 42, trained: 1 });
    expect(score({ "2026-12-15": 9 })).toMatchObject({ sets: 9, plannedSets: 45 });
  });

  it("stops at the plan, so sets past it add nothing", () => {
    const plan = { days: 3, sets: 40 };
    const [full, over] = [score({ "2026-12-15": 40 }, plan), score({ "2026-12-15": 90 }, plan)];
    expect([full.sets, over.sets]).toEqual([40, 40]);
    expect(outcomesOf(challenge, week, [full, over])).toEqual(["tied", "tied"]);
  });

  it("goes to whoever is further through their own plan, on the same number of days", () => {
    const [longer, shorter] = [
      score({ "2026-12-15": 18 }, { days: 3, sets: 40 }),
      score({ "2026-12-15": 20 }, { days: 3, sets: 60 }),
    ];
    expect([longer.trained, shorter.trained]).toEqual([1, 1]);
    expect(outcomesOf(challenge, week, [longer, shorter])).toEqual(["won", "lost"]);
  });

  it("freezes the sets planned beside the days", () => {
    const frozen = plansToFreeze({ plans: new Map() }, challenge, [{ member, lifter: lifter({ "2026-12-08": 16 }) }]);
    expect(frozen).toEqual([{ athleteId, weekOf: week.from, planned: 3, plannedSets: 48 }]);
  });
});

it("one lift goes to the biggest gain, not the quickest for their level", () => {
  const side = { trained: 0, planned: 0, metres: null };
  const [quicker, stronger] = [
    { ...side, score: 1.6, gainPct: 1.9 },
    { ...side, score: 0.9, gainPct: 3.2 },
  ];
  const duel: Period = { kind: "duel", from: "2026-12-07", to: "2027-01-03" };
  expect(outcomesOf(challenge, duel, [quicker, stronger])).toEqual(["lost", "won"]);
});
