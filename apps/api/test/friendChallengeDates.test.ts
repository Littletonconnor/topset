// A challenge on dates the lifter picked: it runs for as long from
// a later yes, counts a whole week of plan from any weekday, sits beside
// another on other days, and refuses dates nobody could race on.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID, ExerciseID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { planWeeks } from "../src/services/friendChallengeDates.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { newId } from "../src/services/ids.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
/** Tuesday 15 December. */
const today = (): Deps => at(SEED_NOW.toISOString());

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function friends(): Promise<{ ana: Caller; ben: Caller }> {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(today(), ben);
  await acceptFriendInvite(today(), ana, code);
  return { ana, ben };
}

const on = (
  friend: Caller,
  dates: [string | null, string | null],
  over: Partial<ChallengeSpec> = {},
): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
  friend_ids: [friend.athleteId],
  exercise_id: null,
  weeks: null,
  starts: "dates",
  starts_on: dates[0],
  ends_on: dates[1],
  rematch_of: null,
  goal_m: null,
  target: null,
  load_lb: null,
  even: false,
  head_start: false,
  playing_for: null,
  ...over,
});

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a challenge on picked dates", () => {
  it("moves to the day of a later yes for as long, and counts one whole week of plan", async () => {
    const { ana, ben } = await friends();
    const picked = on(ben, ["2026-12-15", "2026-12-21"]);
    expect(await startChallenge(today(), ana, picked)).toBeNull();
    expect(await acceptChallenge(at("2026-12-17T12:00:00Z"), ben, picked.id)).toBeNull();
    const [running] = (await getChallenges(at("2026-12-17T12:00:00Z"), ana)).running;
    expect([running?.starts_on, running?.ends_on]).toEqual(["2026-12-17", "2026-12-23"]);

    const calendar = on(ben, ["2026-12-28", "2027-01-03"]);
    expect(await startChallenge(at("2026-12-28T12:00:00Z"), ana, calendar)).toBeNull();
    expect(await acceptChallenge(at("2026-12-28T12:00:00Z"), ben, calendar.id)).toBeNull();
    const week = (await getChallenges(at("2026-12-28T12:00:00Z"), ana)).running.find((c) => c.id === calendar.id);
    const planned = (challenge: typeof week) => challenge?.members.map((m) => m.planned);
    expect(planned(running)).toEqual(planned(week));
  });

  it("starts beside one on other days, never on the same", async () => {
    const { ana, ben } = await friends();
    expect(await startChallenge(today(), ana, on(ben, ["2027-01-01", "2027-01-31"]))).toBeNull();
    expect(await startChallenge(today(), ana, on(ben, ["2026-12-15", "2026-12-31"]))).toBeNull();
    const clash = await startChallenge(today(), ana, on(ben, ["2027-01-31", "2027-02-06"]));
    expect(clash?.error.code).toBe("not_allowed");
  });

  it("refuses dates that are missing, backwards, over, too long or too far off", async () => {
    const { ana, ben } = await friends();
    const refused = async (spec: ChallengeSpec) => (await startChallenge(today(), ana, spec))?.error.code;
    expect(await refused(on(ben, ["2026-12-15", null]))).toBe("invalid_input");
    expect(await refused(on(ben, ["2026-12-18", "2026-12-17"]))).toBe("not_allowed");
    expect(await refused(on(ben, ["2026-12-14", "2026-12-14"]))).toBe("not_allowed");
    expect(await refused(on(ben, ["2026-12-06", "2026-12-20"]))).toBe("not_allowed");
    expect(await refused(on(ben, ["2026-12-15", "2027-03-09"]))).toBe("not_allowed");
    expect(await refused(on(ben, ["2027-02-20", "2027-02-26"]))).toBe("not_allowed");
  });

  it("runs one lift for any length from two weeks", async () => {
    const { ana, ben } = await friends();
    const lift = { kind: "duel" as const, exercise_id: ExerciseID.parse("barbell-bench-press") };
    const short = await startChallenge(today(), ana, on(ben, ["2026-12-15", "2026-12-27"], lift));
    expect(short?.error.message).toContain("2 weeks");
    const picked = on(ben, ["2026-12-15", "2027-01-05"], lift);
    expect(await startChallenge(today(), ana, picked)).toBeNull();
    expect(await acceptChallenge(today(), ben, picked.id)).toBeNull();
    const [running] = (await getChallenges(today(), ana)).running;
    expect([running?.ends_on, running?.members.map((m) => m.gain_pct)]).toEqual(["2027-01-05", [0, 0]]);
  });
});

it("cuts picked dates into weeks from the first day, and the rest at Mondays", () => {
  const span = { startsOn: "2026-12-25", endsOn: "2027-01-03" };
  expect(planWeeks({ ...span, starts: "dates" }).map((w) => [w.from, w.to])).toEqual([
    ["2026-12-25", "2026-12-31"],
    ["2027-01-01", "2027-01-03"],
  ]);
  expect(planWeeks({ ...span, starts: "now" }).map((w) => [w.from, w.to])).toEqual([
    ["2026-12-25", "2026-12-27"],
    ["2026-12-28", "2027-01-03"],
  ]);
});

describe("a challenge past its last day", () => {
  it("has its result as soon as the last day is over for everyone, and not before", async () => {
    const { ana, ben } = await friends();
    const picked = on(ben, ["2026-12-15", "2026-12-16"]);
    expect(await startChallenge(today(), ana, picked)).toBeNull();
    expect(await acceptChallenge(today(), ben, picked.id)).toBeNull();
    // Still 16 December where they live.
    const [ended] = (await getChallenges(at("2026-12-17T02:00:00Z"), ana)).running;
    expect(ended?.members.every((m) => m.score !== null)).toBe(true);
    const done = await getChallenges(at("2026-12-17T13:00:00Z"), ana);
    expect(done.running).toEqual([]);
    expect(done.past.map((r) => [r.from, r.to])).toEqual([["2026-12-15", "2026-12-16"]]);
  });
});
