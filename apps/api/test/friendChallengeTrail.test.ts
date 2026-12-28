// A running challenge's board data: days trained this week, a duel's gain
// week by week with the usual pace.
import type { ChallengeSpec } from "@topset/schema/challenges.ts";
import { AthleteID, ChallengeID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller, Deps } from "../src/services/caller.ts";
import { acceptChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { startChallenge } from "../src/services/friendChallengeStart.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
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

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

describe("a challenge's board", () => {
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
