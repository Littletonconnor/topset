// The goal and experience, which signing up doesn't ask: until the lifter
// gives them, an AI is told to ask instead of trusting the ones filled in.
import type { AthleteProfile } from "@topset/schema/athlete.ts";
import { afterAll, beforeAll, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { saveAthlete } from "../src/services/athletes.ts";
import { userCaller } from "../src/services/caller.ts";
import { athleteProfile } from "../src/services/profile.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;
const lifter = userCaller(seededAthleteId(1));

beforeAll(async () => {
  database = await createTestDatabase();
});

afterAll(async () => {
  await database.drop();
});

/** What a phone from before `basics_answered` sends. */
const olderPhone: AthleteProfile = {
  display_name: "Sam",
  tz: "America/Chicago",
  experience: "advanced",
  goal: "strength",
  goal_note: null,
  schedule: { days: ["mon", "tue", "thu", "fri"], session_minutes: 75 },
  constraints: [],
  bodyweight_lb: null,
  birth_year: null,
  sex: null,
};

async function readAfter(profile: AthleteProfile) {
  await saveAthlete(database.deps, lifter, profile);
  const { headline, caveats } = await athleteProfile(database.deps, lifter);
  return { opens: headline.split(",")[0], asks: caveats.join(" ").includes("Ask what they train for") };
}

it("tells an AI to ask for the goal and experience until the lifter has given them", async () => {
  const answered = { opens: "Advanced", asks: false };
  const unanswered = { opens: "Goal and experience not given yet", asks: true };
  expect(await readAfter(olderPhone)).toEqual(answered);
  expect(await readAfter({ ...olderPhone, basics_answered: false })).toEqual(unanswered);
  expect(await readAfter(olderPhone), "a phone that leaves it out changes nothing").toEqual(unanswered);
  expect(await readAfter({ ...olderPhone, basics_answered: true })).toEqual(answered);
});
