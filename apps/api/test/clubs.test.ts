// Running clubs: a maker invites friends, members invite their own, everyone
// sees what each ran this month (you first, then by name, never ranked, and
// non-friends by first name and initial), the maker sets the goal, a month
// that ends is kept with whether it was reached, and a lifter is in at most 3.
import { describe, expect, it } from "vitest";
import { inviteToClub, joinClub, makeClub } from "../src/services/clubActions.ts";
import { leaveClub } from "../src/services/clubEnd.ts";
import { setClubGoal } from "../src/services/clubGoal.ts";
import { getClubs } from "../src/services/clubReads.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { LATER, MILE, at, befriend, club, lifter, runOn, today, useClubWorld } from "./clubWorld.ts";
useClubWorld();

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
    const ben2 = running[0]?.members.find((m) => m.display_name === "Ben Cole");
    expect(ben2?.runs).toEqual([{ local_date: "2026-12-17", metres: 8000, seconds: 1800 }]);
    expect(running.map((c) => [c.maker, c.can_rename, c.can_delete, c.closes_on])).toEqual([
      ["Ana Ruiz", true, true, null],
    ]);

    expect(await leaveClub(at(LATER), cam, made.id)).toBeNull();
    const after = (await getClubs(at("2027-01-02T12:00:00Z"), ana)).clubs;
    expect(after.map((c) => [c.goal_choices.usual_m, Math.round(c.goal_choices.challenging_m / MILE)])).toEqual([
      [13_000, 9],
    ]);
    expect(after.flatMap((c) => c.members.map((m) => m.usual_m))).toEqual([5000, 8000]);
    expect(after.flatMap((c) => c.members.map((m) => m.display_name))).toEqual(["Ana Ruiz", "Ben Cole"]);
    expect(after.map((c) => [c.month, c.metres, c.months])).toEqual([
      ["2027-01", 0, [{ month: "2026-12", goal_m: 15_000, metres: 16_000, mine_m: 5000, reached: true }]],
    ]);
  });
});

describe("who a club takes", () => {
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
