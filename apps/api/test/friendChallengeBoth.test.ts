// Both of us: two friends each keep their own plan for one week. Nobody wins
// alone: the week is kept only when both trained every planned day, and it
// never moves the head-to-head record.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendPage } from "../src/services/friendReads.ts";
import { isFailure } from "../src/services/failures.ts";
import { newId } from "../src/services/ids.ts";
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

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("both of us", () => {
  it("runs a week for two, and a week neither kept ends with no trophy and no record", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const { code } = await getFriendLink(today(), ben);
    expect(isFailure(await acceptFriendInvite(today(), ana, code))).toBe(false);
    const spec: ChallengeSpec = {
      id: newId("chl", ChallengeID),
      kind: "both",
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
      friend_ids: [ben.athleteId],
    };
    expect(await startChallenge(today(), ana, spec)).toBeNull();
    expect(await acceptChallenge(today(), ben, spec.id)).toBeNull();
    const running = await getChallenges(today(), ana);
    expect(running.running.map((c) => [c.kind, c.ends_on])).toEqual([["both", "2026-12-20"]]);
    expect(running.running[0]?.members.every((m) => typeof m.planned === "number")).toBe(true);

    const done = await getChallenges(at("2026-12-22T12:00:00Z"), ana);
    expect(done.past.map((r) => [r.kind, r.outcome, r.trophies])).toEqual([["both", "lost", []]]);
    expect(done.past[0]?.members.map((m) => m.outcome)).toEqual(["lost", "lost"]);
    const page = await friendPage(at("2026-12-22T12:00:00Z"), ben, ana.athleteId);
    expect(isFailure(page) ? null : page.record).toEqual({ won: 0, lost: 0, tied: 0 });
  });

  it("takes exactly one friend", async () => {
    const ana = await lifter("Ana");
    const spec = { id: newId("chl", ChallengeID), kind: "both", exercise_id: null, weeks: null } as const;
    const refused = await startChallenge(today(), ana, {
      ...spec,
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
      friend_ids: [],
    });
    expect(refused?.error.code).toBeDefined();
  });
});
