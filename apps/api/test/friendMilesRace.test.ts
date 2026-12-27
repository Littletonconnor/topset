// A miles race: a group of 2 to 30 runs 4 weeks; each week goes to whoever
// ran farthest, shown as last week's top three, and the race to whoever ran
// farthest over all 4 weeks, earning Miles race won.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, CatalogExerciseID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
import { saveSession } from "../src/services/logSession.ts";
import { listSessions } from "../src/services/sessions.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const today = (): Deps => at(SEED_NOW.toISOString());
const AFTER_RACE = "2027-01-12T12:00:00Z";

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function friends(): Promise<{ ana: Caller; ben: Caller }> {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(today(), ben);
  const added = await acceptFriendInvite(today(), ana, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
  return { ana, ben };
}

const spec = (over: Partial<ChallengeSpec> & Pick<ChallengeSpec, "friend_ids" | "kind">): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  exercise_id: null,
  weeks: null,
  starts: "now",
  starts_on: null,
  ends_on: null,
  rematch_of: null,
  goal_m: null,
  target: null,
  load_lb: null,
  even: false,
  head_start: false,
  playing_for: null,
  ...over,
});

/** An outdoor run of `metres` on `localDate`, logged like the phone's Log a run. */
async function runOn(of: Caller, localDate: string, metres: number) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises: [
      {
        ...first,
        id: newId("sex", SessionExerciseID),
        exercise_id: CatalogExerciseID.parse("outdoor-run"),
        sets: [
          {
            ...set,
            id: newId("set", SetID),
            position: 1,
            type: "working",
            load_lb: null,
            reps: null,
            rpe: null,
            duration_s: Math.round(metres / 3),
            distance_m: metres,
            planned: null,
          },
        ],
      },
    ],
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

/** Ana, Ben and Cy in a race from Tuesday Dec 15: Ana 5 km then 9 km, Ben 8 km, Cy nothing. */
async function raced(): Promise<{ ana: Caller; id: ChallengeSpec["id"] }> {
  const { ana, ben } = await friends();
  const cy = await lifter("Cy");
  const { code } = await getFriendLink(today(), cy);
  const added = await Promise.all([ana, ben].map(async (who) => acceptFriendInvite(today(), who, code)));
  expect(added.some(isFailure)).toBe(false);
  const race = spec({ kind: "miles_race", friend_ids: [ben.athleteId, cy.athleteId] });
  expect(await startChallenge(today(), ana, race)).toBeNull();
  expect(await acceptChallenge(today(), ben, race.id)).toBeNull();
  expect(await acceptChallenge(today(), cy, race.id)).toBeNull();
  await runOn(ana, "2026-12-16", 5000);
  await runOn(ben, "2026-12-17", 8000);
  await runOn(ana, "2026-12-23", 9000);
  return { ana, id: race.id };
}

describe("a miles race", () => {
  it("runs 4 weeks and shows last week's top three by distance, this week's distance and the total", async () => {
    const { ana, id } = await raced();
    const week2 = await getChallenges(at("2026-12-23T18:00:00Z"), ana);
    const running = week2.running.find((c) => c.id === id);
    expect(running?.ends_on).toBe("2027-01-10");
    expect(running?.last_week?.places.map((p) => [p.display_name, p.score, p.place])).toEqual([
      ["Ben", 8000, 1],
      ["Ana", 5000, 2],
      ["Cy", 0, 3],
    ]);
    const mine = running?.members.find((m) => m.me);
    expect([mine?.metres, mine?.total_m, mine?.weeks_won, mine?.season_points]).toEqual([9000, 14_000, 0, null]);
  });

  it("goes to whoever ran farthest over all 4 weeks, with Miles race won", async () => {
    const { ana, id } = await raced();
    const done = await getChallenges(at(AFTER_RACE), ana);
    const final = done.past.find((r) => r.challenge_id === id && r.kind === "miles_race");
    expect([final?.outcome, final?.trophies, final?.members.map((m) => m.metres)]).toEqual([
      "won",
      ["miles_race_won"],
      [14_000, 8000, 0],
    ]);
    expect(done.past.filter((r) => r.challenge_id === id && r.kind === "miles_week")).toHaveLength(4);
    expect(done.trophies).toEqual([{ kind: "miles_race_won", count: 1 }]);
  });
});
