// The week friends share: a plate on the bar for each planned workout done,
// walks and runs as distance and never as a plate, and nobody on it who
// keeps their days to themselves. A race can count the whole week, with
// walks beside runs, and the reader's own workouts come back with cheers.
import type { WeekTogether } from "@topset/schema/friends.ts";
import { AthleteID, CatalogExerciseID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { cheerWorkout } from "../src/services/friendCheers.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const MONDAY = "2026-12-14";
const TUESDAY = "2026-12-15";
const deps = () => ({ ...database.deps, now: () => new Date("2026-12-17T12:00:00Z") });

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3({ ...database.deps, now: () => SEED_NOW }, { id, name });
  return userCaller(id);
}

async function pair() {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(deps(), ben);
  await acceptFriendInvite(deps(), ana, code);
  return { ana, ben };
}

/** A copy of the lifter's own first workout on another day, or a walk or run of `metres`. */
async function train(of: Caller, day: string, outing?: { exercise: string; metres: number }) {
  const [session] = await listSessions(deps(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const lift = { ...first, id: newId("sex", SessionExerciseID), sets: [{ ...set, id: newId("set", SetID) }] };
  const refused = await saveSession(deps(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: day,
    started_at: `${day}T18:00:00.000Z`,
    ended_at: `${day}T19:00:00.000Z`,
    exercises: [
      outing === undefined
        ? lift
        : {
            ...lift,
            exercise_id: CatalogExerciseID.parse(outing.exercise),
            sets: lift.sets.map((each) =>
              Object.assign(each, {
                type: "working",
                load_lb: null,
                reps: null,
                rpe: null,
                duration_s: 1200,
                distance_m: outing.metres,
                planned: null,
              }),
            ),
          },
    ],
  });
  if (isFailure(refused)) {
    throw new Error(refused.error.message);
  }
}

const platesOf = (week: WeekTogether, of: Caller) => week.plates.filter((p) => p.athlete_id === of.athleteId);
const metresOf = (week: WeekTogether, of: Caller) =>
  week.distances.find((entry) => entry.athlete_id === of.athleteId)?.metres ?? 0;

describe("the week friends share", () => {
  it("adds a plate for a lifting day, and distance but no plate for a walk or a run", async () => {
    const { ana, ben } = await pair();
    const before = (await friendsTab(deps(), ana)).week;
    const planned = before.planned;
    await train(ben, TUESDAY, { exercise: "walk", metres: 3000 });
    await train(ben, TUESDAY, { exercise: "outdoor-run", metres: 2000 });
    const moved = (await friendsTab(deps(), ana)).week;
    expect(platesOf(moved, ben)).toHaveLength(platesOf(before, ben).length);
    expect(metresOf(moved, ben) - metresOf(before, ben)).toBe(5000);
    expect(moved.distances[0]?.athlete_id).toBe(ben.athleteId);
    expect(moved.planned).toBe(planned);
  });

  it("puts plates on in the order they were lifted, never more than a lifter planned", async () => {
    const { ana, ben } = await pair();
    await Promise.all([14, 15, 16, 17].map(async (day) => train(ben, `2026-12-${day}`)));
    const tab = await friendsTab(deps(), ana);
    const planned = tab.people.find((person) => person.athlete_id === ben.athleteId)?.week?.planned ?? 0;
    expect(platesOf(tab.week, ben)).toHaveLength(Math.min(4, planned));
    const days = tab.week.plates.map((plate) => plate.local_date);
    expect(days).toEqual(days.toSorted());
  });

  it("leaves out someone who keeps their days to themselves", async () => {
    const { ana, ben } = await pair();
    await train(ben, MONDAY);
    await train(ben, TUESDAY, { exercise: "walk", metres: 3000 });
    await putFriendSharing(deps(), ben, { days: false, workouts: true, strength: true, weights: false });
    const { week } = await friendsTab(deps(), ana);
    expect(platesOf(week, ben)).toEqual([]);
    expect(metresOf(week, ben)).toBe(0);
  });

  it("shows only the walk for a walk on the day of a workout, and only the lifts for the workout", async () => {
    const { ana, ben } = await pair();
    await train(ben, TUESDAY);
    await train(ben, TUESDAY, { exercise: "walk", metres: 3000 });
    const { latest } = await friendsTab(deps(), ana);
    const [walk, ...others] = latest.filter((each) => each.athlete_id === ben.athleteId && each.metres !== null);
    expect(others).toEqual([]);
    expect(walk?.lifts.map((lift) => lift.exercise_id)).toEqual(["walk"]);
    const workout = latest.find((each) => each.local_date === TUESDAY && each.metres === null);
    expect(workout?.lifts).toHaveLength(1);
    expect(workout?.lifts[0]?.exercise_id).not.toBe("walk");
  });

  it("sends the reader's own workouts back with who cheered them", async () => {
    const { ana, ben } = await pair();
    const [mine] = (await friendsTab(deps(), ben)).mine;
    if (mine === undefined) {
      throw new Error("week3 seeds a recent workout");
    }
    await cheerWorkout(deps(), ana, { owner: ben.athleteId, sessionId: mine.session_id });
    const [cheered] = (await friendsTab(deps(), ben)).mine;
    expect(cheered?.cheered_by.map((each) => each.display_name)).toEqual(["Ana"]);
  });
});

describe("a race over this week", () => {
  it("counts everything since Monday, walks beside runs", async () => {
    const { ana, ben } = await pair();
    await train(ben, MONDAY, { exercise: "walk", metres: 3000 });
    await train(ana, TUESDAY, { exercise: "outdoor-run", metres: 2000 });
    const id = newId("chl", ChallengeID);
    const spec = { exercise_id: null, weeks: null, rematch_of: null, goal_m: null, even: false };
    const started = { ...spec, id, kind: "miles" as const, friend_ids: [ben.athleteId], starts: "this_week" as const };
    expect(await startChallenge(deps(), ana, started)).toBeNull();
    expect(await acceptChallenge(deps(), ben, id)).toBeNull();
    const race = (await getChallenges(deps(), ana)).running.find((each) => each.id === id);
    expect(race).toMatchObject({ starts_on: MONDAY, ends_on: "2026-12-20" });
    const metres = new Map(race?.members.map((member) => [member.display_name, member.metres]));
    expect(metres.get("Ben")).toBeGreaterThan(metres.get("Ana") ?? 0);
  });

  it("counts a walk in a race that was already on, whenever it started", async () => {
    const { ana, ben } = await pair();
    const id = newId("chl", ChallengeID);
    const spec = { exercise_id: null, weeks: null, rematch_of: null, goal_m: null, even: false };
    const started = { ...spec, id, kind: "miles" as const, friend_ids: [ben.athleteId], starts: "now" as const };
    expect(await startChallenge(deps(), ana, started)).toBeNull();
    expect(await acceptChallenge(deps(), ben, id)).toBeNull();
    await train(ben, "2026-12-17", { exercise: "walk", metres: 2500 });
    const race = (await getChallenges(deps(), ana)).running.find((each) => each.id === id);
    expect(race?.members.find((member) => member.display_name === "Ben")?.metres).toBe(2500);
  });
});
