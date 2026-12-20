// Running clubs: a maker invites friends, members invite their own, everyone
// sees what each ran this month (you first, then by name, never ranked, and
// non-friends by first name and initial), the maker sets the goal, a month
// that ends is kept with whether it was reached, and a lifter is in at most 3.
import type { ClubSpec } from "@topset/schema/clubs.ts";
import { AthleteID, CatalogExerciseID, ClubID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { inviteToClub, joinClub, leaveClub, makeClub } from "../src/services/clubActions.ts";
import { setClubGoal } from "../src/services/clubGoal.ts";
import { getClubs } from "../src/services/clubReads.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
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
const LATER = "2026-12-19T12:00:00Z";
const MILE = 1609.344;

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

async function befriend(one: Caller, other: Caller) {
  const { code } = await getFriendLink(today(), other);
  const added = await acceptFriendInvite(today(), one, code);
  if (isFailure(added)) {
    throw new Error(added.error.message);
  }
}

const club = (friends: readonly Caller[]): ClubSpec => ({
  id: newId("clb", ClubID),
  name: "Dawn milers",
  friend_ids: friends.map((f) => f.athleteId),
});

/** An outdoor run of `metres` on `localDate`, logged like the phone's Log a run. */
async function runOn(of: Caller, localDate: string, metres: number) {
  const [session] = await listSessions(today(), of, { from: "2026-12-01", to: "2026-12-31" });
  const [first] = session?.exercises ?? [];
  const [set] = first?.sets ?? [];
  if (session === undefined || first === undefined || set === undefined) {
    throw new Error("week3 seeds sessions");
  }
  const exercise = {
    ...first,
    id: newId("sex", SessionExerciseID),
    exercise_id: CatalogExerciseID.parse("outdoor-run"),
  };
  const run = { ...set, id: newId("set", SetID), position: 1, type: "working" as const, load_lb: null, reps: null };
  const refused = await saveSession(today(), of, {
    ...session,
    id: newId("ses", SessionID),
    local_date: localDate,
    exercises: [{ ...exercise, sets: [{ ...run, rpe: null, duration_s: 1800, distance_m: metres, planned: null }] }],
  });
  expect(refused).toBeNull();
}

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a running club", () => {
  it("adds up everyone's month, unranked, with the goal its maker sets, and keeps the month once it ends", async () => {
    const [ana, ben, cam] = [await lifter("Ana Ruiz"), await lifter("Ben Cole"), await lifter("Cam Lee")];
    await befriend(ana, ben);
    await befriend(ben, cam);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    expect(await makeClub(today(), ana, made)).toBeNull();

    const invited = await getClubs(today(), ben);
    expect(invited.clubs.map((c) => [c.name, c.state, c.invited_by, Math.round(c.goal_m)])).toEqual([
      ["Dawn milers", "invited", "Ana Ruiz", Math.round(20 * MILE)],
    ]);
    expect(await joinClub(today(), ben, made.id)).toBeNull();
    expect(await inviteToClub(today(), ben, { id: made.id, friendIds: [cam.athleteId] })).toBeNull();
    expect(await joinClub(today(), cam, made.id)).toBeNull();

    await runOn(ana, "2026-12-16", 5000);
    await runOn(ben, "2026-12-17", 8000);
    await runOn(cam, "2026-12-18", 3000);
    expect(await setClubGoal(today(), ana, { id: made.id, goal: { goal_m: 15_000 } })).toBeNull();
    const refused = await setClubGoal(today(), ben, { id: made.id, goal: { goal_m: 1 } });
    expect(refused?.error.code).toBe("not_allowed");

    const running = (await getClubs(at(LATER), ana)).clubs;
    expect(running.map((c) => [c.goal_m, c.metres, c.can_edit_goal])).toEqual([[15_000, 16_000, true]]);
    expect(running.flatMap((c) => c.members.map((m) => [m.display_name, m.friend, m.metres]))).toEqual([
      ["Ana Ruiz", false, 5000],
      ["Ben Cole", true, 8000],
      ["Cam L.", false, 3000],
    ]);

    expect(await leaveClub(at(LATER), cam, made.id)).toBeNull();
    const after = (await getClubs(at("2027-01-02T12:00:00Z"), ana)).clubs;
    expect(after.flatMap((c) => c.members.map((m) => m.display_name))).toEqual(["Ana Ruiz", "Ben Cole"]);
    expect(after.map((c) => [c.month, c.metres, c.months])).toEqual([
      ["2027-01", 0, [{ month: "2026-12", goal_m: 15_000, metres: 16_000, reached: true }]],
    ]);
  });

  it("invites only friends, and a lifter is in at most 3 clubs", async () => {
    const [ana, ben, cam] = [await lifter("Ana"), await lifter("Ben"), await lifter("Cam")];
    await befriend(ana, ben);
    const stranger = await makeClub(today(), ana, club([cam]));
    expect(stranger?.error.code).toBe("not_found");
    expect(await makeClub(today(), ana, club([ben]))).toBeNull();
    expect(await makeClub(today(), ana, club([ben]))).toBeNull();
    expect(await makeClub(today(), ana, club([ben]))).toBeNull();
    expect((await makeClub(today(), ana, club([])))?.error.code).toBe("not_allowed");
    const { clubs } = await getClubs(today(), ben);
    expect(clubs.map((c) => c.state)).toEqual(["invited", "invited", "invited"]);
  });
});

describe("a club's maker deleting their account", () => {
  it("ends for everyone when its maker deletes their account, freeing their places", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await befriend(ana, ben);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    expect(await joinClub(today(), ben, made.id)).toBeNull();
    await deleteAccount(today(), ana);
    expect((await getClubs(today(), ben)).clubs).toEqual([]);
    expect(await makeClub(today(), ben, club([]))).toBeNull();
    expect(await makeClub(today(), ben, club([]))).toBeNull();
    expect(await makeClub(today(), ben, club([]))).toBeNull();
  });
});
