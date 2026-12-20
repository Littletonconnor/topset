// Running club states: who invited whom, Not now asked once more, invites that
// lapse, renaming and deleting, the last member leaving, and quiet clubs closing.
import { describe, expect, it } from "vitest";
import { declineClub, inviteToClub, joinClub, makeClub } from "../src/services/clubActions.ts";
import { deleteClub, leaveClub } from "../src/services/clubEnd.ts";
import { renameClub } from "../src/services/clubGoal.ts";
import { getClubs } from "../src/services/clubReads.ts";
import { at, befriend, club, lifter, today, useClubWorld } from "./clubWorld.ts";
useClubWorld();

describe("who's in a club and who isn't yet", () => {
  it("shows who invited whom, keeps Not now, and asks again only once", async () => {
    const [ana, ben] = [await lifter("Ana Ruiz"), await lifter("Ben Cole")];
    await befriend(ana, ben);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    const states = async () =>
      (await getClubs(today(), ana)).clubs.flatMap((c) =>
        c.members.filter((m) => !m.me).map((m) => [m.state, m.invited_by, m.can_invite_again]),
      );
    expect(await states()).toEqual([["invited", "Ana Ruiz", false]]);
    const [invite] = (await getClubs(today(), ben)).clubs;
    expect(invite?.invite_ends_on).toBe("2027-02-28");

    expect(await declineClub(today(), ben, made.id)).toBeNull();
    expect(await states()).toEqual([["declined", "Ana Ruiz", true]]);
    expect(await inviteToClub(today(), ana, { id: made.id, friendIds: [ben.athleteId] })).toBeNull();
    expect(await states()).toEqual([["invited", "Ana Ruiz", false]]);
    expect(await declineClub(today(), ben, made.id)).toBeNull();
    expect(await inviteToClub(today(), ana, { id: made.id, friendIds: [ben.athleteId] })).toBeNull();
    expect(await states()).toEqual([["declined", "Ana Ruiz", false]]);
    expect((await getClubs(today(), ben)).clubs).toEqual([]);
  });

  it("lets an unanswered invite end with the month after next", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await befriend(ana, ben);
    expect(await makeClub(today(), ana, club([ben]))).toBeNull();
    expect((await getClubs(at("2027-02-27T12:00:00Z"), ben)).clubs).toHaveLength(1);
    expect((await getClubs(at("2027-03-02T12:00:00Z"), ben)).clubs).toEqual([]);
    const [mine] = (await getClubs(at("2027-03-02T12:00:00Z"), ana)).clubs;
    expect(mine?.members.map((m) => m.me)).toEqual([true]);
  });

  it("treats a lapsed invite as nobody: it can't be accepted, and the club may ask again", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await befriend(ana, ben);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    const later = at("2027-03-02T12:00:00Z");
    expect((await joinClub(later, ben, made.id))?.error.code).toBe("not_found");
    expect(await inviteToClub(later, ana, { id: made.id, friendIds: [ben.athleteId] })).toBeNull();
    expect((await getClubs(later, ben)).clubs.map((c) => c.state)).toEqual(["invited"]);
    expect(await joinClub(later, ben, made.id)).toBeNull();
  });
});

describe("renaming, deleting and clubs that don't linger", () => {
  it("lets only the maker rename and delete, and deleting ends it for everyone", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await befriend(ana, ben);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    expect(await joinClub(today(), ben, made.id)).toBeNull();
    expect((await renameClub(today(), ben, { id: made.id, rename: { name: "Nope" } }))?.error.code).toBe("not_allowed");
    expect(await renameClub(today(), ana, { id: made.id, rename: { name: "Track Tuesdays" } })).toBeNull();
    expect((await getClubs(today(), ben)).clubs.map((c) => [c.name, c.can_rename, c.can_delete])).toEqual([
      ["Track Tuesdays", false, false],
    ]);
    expect((await deleteClub(today(), ben, made.id))?.error.code).toBe("not_allowed");
    expect(await deleteClub(today(), ana, made.id)).toBeNull();
    expect((await getClubs(today(), ben)).clubs).toEqual([]);
    expect((await getClubs(today(), ana)).clubs).toEqual([]);
  });

  it("ends a club when its last member leaves", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await befriend(ana, ben);
    const made = club([ben]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    expect(await leaveClub(today(), ana, made.id)).toBeNull();
    expect((await getClubs(today(), ben)).clubs).toEqual([]);
    expect((await joinClub(today(), ben, made.id))?.error.code).toBe("not_found");
  });

  it("warns after two quiet months and closes after three", async () => {
    const ana = await lifter("Ana");
    const made = club([]);
    expect(await makeClub(today(), ana, made)).toBeNull();
    expect((await getClubs(at("2027-02-10T12:00:00Z"), ana)).clubs.map((c) => c.closes_on)).toEqual([null]);
    expect((await getClubs(at("2027-03-10T12:00:00Z"), ana)).clubs.map((c) => c.closes_on)).toEqual(["2027-03-31"]);
    expect((await getClubs(at("2027-04-02T12:00:00Z"), ana)).clubs).toEqual([]);
    expect((await leaveClub(at("2027-04-02T12:00:00Z"), ana, made.id))?.error.code).toBe("not_found");
    expect(await makeClub(today(), ana, club([]))).toBeNull();
  });
});
