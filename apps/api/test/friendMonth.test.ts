// Friends in the month: last calendar month for the reader and each friend,
// through each friend's switches, with the three awards and their ties.
import type { MonthPerson } from "@topset/schema/friendMonth.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { awardsOf, friendsMonth, lastMonth, topLift } from "../src/services/friendMonth.ts";
import { putFriendSharing } from "../src/services/friendships.ts";
import { newId } from "../src/services/ids.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

const person = (name: string, figures: Partial<MonthPerson>): MonthPerson => ({
  athlete_id: newId("ath", AthleteID),
  display_name: name,
  me: false,
  days: null,
  planned: null,
  strength_pct: null,
  top_lift: null,
  new_bests: null,
  ...figures,
});

describe("friends in the month", () => {
  it("is the calendar month before today's", () => {
    expect(lastMonth("2026-12-20")).toEqual({ month: "2026-11", from: "2026-11-01", to: "2026-11-30" });
    expect(lastMonth("2027-01-01")).toEqual({ month: "2026-12", from: "2026-12-01", to: "2026-12-31" });
    expect(lastMonth("2028-03-05").to).toBe("2028-02-29");
  });

  it("gives each award to the top score, ties to everyone tied, and none when nobody scored", () => {
    const ana = person("ana", { days: 12, planned: 12, strength_pct: 2.5, new_bests: 3 });
    const ben = person("ben", { days: 14, planned: 12, strength_pct: 2.5, new_bests: 0 });
    const cy = person("cy", { days: 6, planned: 12 });
    const awards = awardsOf([ana, ben, cy]);
    // Both did all their plan; Ben trained more days.
    expect(awards.filter((a) => a.kind === "consistent").map((a) => a.athlete_id)).toEqual([ben.athlete_id]);
    expect(awards.filter((a) => a.kind === "strength").map((a) => a.athlete_id)).toEqual([
      ana.athlete_id,
      ben.athlete_id,
    ]);
    expect(awards.filter((a) => a.kind === "bests").map((a) => a.athlete_id)).toEqual([ana.athlete_id]);
    expect(awardsOf([cy, person("di", { strength_pct: -1 })]).map((a) => a.kind)).toEqual(["consistent"]);
  });

  it("lists the reader first, and a friend's switched-off figures as unknown", async () => {
    const [ana, ben] = await Promise.all([lifter("Ana"), lifter("Ben")]);
    expect((await friendsMonth(database.deps, ana)).people).toEqual([]);
    const { code } = await getFriendLink(database.deps, ben);
    await acceptFriendInvite(database.deps, ana, code);
    await putFriendSharing(database.deps, ben, { days: false, workouts: true, strength: false, weights: false });

    const month = await friendsMonth(database.deps, ana);
    expect(month.month).toMatch(/^\d{4}-\d{2}$/u);
    const [me, friend] = month.people;
    expect(me?.me).toBe(true);
    expect(me?.days).not.toBeNull();
    expect(friend?.display_name).toBe("Ben");
    expect(friend?.days).toBeNull();
    expect(friend?.planned).toBeNull();
    expect(friend?.strength_pct).toBeNull();
    expect(friend?.new_bests).toBeNull();
    expect(friend?.top_lift).toBeNull();
    await putFriendSharing(database.deps, ben, { days: false, workouts: true, strength: true, weights: false });
    expect((await friendsMonth(database.deps, ana)).people[1]?.new_bests).not.toBeNull();
  });
});

describe("the lift that rose most in the month", () => {
  it("is the weighted lift that rose most for its size, in pounds, and none when nothing rose", () => {
    const squat = { id: "back-squat", now: 330, before: 318 };
    const bench = { id: "barbell-bench-press", now: 212, before: 200 };
    // Its weight counts the lifter's own, which nobody shares.
    const pullUp = { id: "pull-up", now: 260, before: 200 };
    expect(topLift([squat, bench, pullUp])).toEqual({ exercise_id: "barbell-bench-press", gain_lb: 12 });
    expect(topLift([{ ...squat, now: 318 }, pullUp])).toBeNull();
  });
});
