// A running challenge's board data: days trained this week, a duel's gain
// week by week with the usual pace, a league's weeks won, season points and
// last week's top three.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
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

const spec = (over: Partial<ChallengeSpec> & Pick<ChallengeSpec, "friend_ids">): ChallengeSpec => ({
  id: newId("chl", ChallengeID),
  kind: "week",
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

/** One of the lifter's seeded workouts again, on another day. */
async function trainOn(of: Caller, localDate: string) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  if (session === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const exercises = session.exercises.map((exercise) => ({
    ...exercise,
    id: newId("sex", SessionExerciseID),
    sets: exercise.sets.map((set) => ({ ...set, id: newId("set", SetID) })),
  }));
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises,
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a challenge's board", () => {
  it("a league's board reads weeks won, season points and last week's top three", async () => {
    const { ana, ben } = await friends();
    const cy = await lifter("Cy");
    const { code } = await getFriendLink(today(), cy);
    const added = await Promise.all([ana, ben].map(async (who) => acceptFriendInvite(today(), who, code)));
    expect(added.some(isFailure)).toBe(false);
    const league = spec({ kind: "league", friend_ids: [ben.athleteId, cy.athleteId] });
    expect(await startChallenge(today(), ana, league)).toBeNull();
    expect(await acceptChallenge(today(), ben, league.id)).toBeNull();
    expect(await acceptChallenge(today(), cy, league.id)).toBeNull();
    await trainOn(ana, "2026-12-16");
    await trainOn(ana, "2026-12-17");

    const next = await getChallenges(at("2026-12-22T12:00:00Z"), ana);
    const running = next.running.find((c) => c.id === league.id);
    expect(running?.last_week?.from).toBe("2026-12-15");
    expect(running?.last_week?.places[0]).toMatchObject({ display_name: "Ana", me: true, place: 1 });
    const mine = running?.members.find((m) => m.me);
    expect([mine?.weeks_won, (mine?.season_points ?? 0) > 0, mine?.days]).toEqual([1, true, []]);
  });

  it("a duel's board reads its gain week by week against the usual gain for each level", async () => {
    const { ana, ben } = await friends();
    const duel = spec({ kind: "duel", friend_ids: [ben.athleteId], exercise_id: "barbell-bench-press", weeks: 4 });
    expect(await startChallenge(today(), ana, duel)).toBeNull();
    expect(await acceptChallenge(today(), ben, duel.id)).toBeNull();
    const read = await getChallenges(at("2026-12-23T12:00:00Z"), ana);
    const mine = read.running.find((c) => c.id === duel.id)?.members.find((m) => m.me);
    expect(mine?.gain_weeks?.length).toBe(2);
    expect(mine?.usual_pct ?? 0).toBeGreaterThan(0);
    expect(mine?.days).toBeNull();
  });
});
