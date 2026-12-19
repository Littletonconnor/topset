// A friend's week counts the days their program plans: on set weekdays and on
// any days alike, where every session sits on its week's first day.
import { AthleteID } from "@topset/schema/ids.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { programVersions, programs } from "../src/db/programs.ts";
import { userCaller } from "../src/services/caller.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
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

describe("a friend's week", () => {
  it("plans the same days whether the program runs on set days or any days", async () => {
    const [ana, ben] = await Promise.all([lifter("Ana"), lifter("Ben")]);
    const { code } = await getFriendLink(database.deps, ben);
    await acceptFriendInvite(database.deps, ana, code);
    const plannedOfBen = async () =>
      (await friendsTab(database.deps, ana)).people.find((person) => person.display_name === "Ben")?.week?.planned;
    const onSetDays = await plannedOfBen();
    expect(onSetDays).toBeGreaterThan(1);

    const [program] = await database.deps.db
      .select({ versionId: programs.currentVersionId })
      .from(programs)
      .where(and(eq(programs.athleteId, ben.athleteId), eq(programs.status, "active")));
    if (program === undefined) {
      throw new Error("week3 seeds a running program");
    }
    await database.deps.db
      .update(programVersions)
      .set({ schedule: "any_days" })
      .where(and(eq(programVersions.athleteId, ben.athleteId), eq(programVersions.id, program.versionId)));

    expect(await plannedOfBen()).toBe(onSetDays);
  });
});
