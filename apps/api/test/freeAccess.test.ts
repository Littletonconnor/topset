// Free access: a person for good, a group for some months, and everyone who
// joined early. It opens the app without a subscription, and never hides one.
import { eq } from "drizzle-orm";
import { ListFreeAccessOutput } from "@topset/schema/mcp/freeAccess.ts";
import { SavePeopleOutput } from "@topset/schema/mcp/developerPeople.ts";
import { afterAll, beforeAll, beforeEach, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { athletes } from "../src/db/athletes.ts";
import { freeAccess } from "../src/db/freeAccess.ts";
import { namedPeople } from "../src/db/people.ts";
import { subscriptions } from "../src/db/subscriptions.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Deps } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { getMembership, readProof, saveMembership } from "../src/services/membership.ts";
import { connectAi } from "./aiConnection.ts";
import { testAppStore, transaction } from "./appleSigned.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

const connor = seededAthleteId(1);
const sam = { ...userCaller(seededAthleteId(2)), email: "sam@example.com" };
const ben = { ...userCaller(seededAthleteId(3)), email: "ben@example.com" };
const NONE = { state: "none", plan: null, until: null, renews: false };
let database: TestDatabase;

const at = (iso: string): Deps => ({ ...database.deps, now: () => new Date(iso) });
const joinedOn = async (caller: typeof sam, iso: string) =>
  database.deps.db
    .update(athletes)
    .set({ createdAt: new Date(iso) })
    .where(eq(athletes.id, caller.athleteId));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: connor, name: "Connor" });
  await seedWeek3(database.deps, { id: sam.athleteId, name: "Sam Kim" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
});

beforeEach(async () => {
  await database.deps.db.delete(freeAccess);
  await database.deps.db.delete(namedPeople);
  await database.deps.db.delete(subscriptions);
  await joinedOn(sam, "2027-01-01T00:00:00Z");
  await joinedOn(ben, "2027-01-01T00:00:00Z");
});

afterAll(async () => database.drop());

async function call(tool: string, args: Record<string, unknown>, { now = "2027-02-10T00:00:00Z", as = connor } = {}) {
  const deps = at(now);
  return mcpAs(deps, await connectAi(deps, as), { developers: [connor] }).call(tool, args);
}
const set = async (args: Record<string, unknown>, now?: string) =>
  ListFreeAccessOutput.parse((await call("set_free_access", args, { now })).structuredContent);
async function name(email: string, group: string) {
  const answer = await call("save_people", { people: [{ email }], add_to: [group] });
  return SavePeopleOutput.parse(answer.structuredContent).people[0]?.id;
}

it("lets someone named before they join train free for good, until it is taken back", async () => {
  const id = await name(sam.email, "family");
  expect((await set({ people: [id], months: null })).headline).toBe("Free for 1 person.");
  expect(await getMembership(at("2036-01-01T00:00:00Z"), sam)).toEqual({ ...NONE, state: "free" });
  expect(await getMembership(database.deps, ben)).toEqual(NONE);
  expect((await set({ people: [id], stop: true })).headline).toBe("Nobody trains free.");
  expect(await getMembership(database.deps, sam)).toEqual(NONE);
});

it("counts a group's months from the later of the gift and joining, and more months add to them", async () => {
  await name(sam.email, "testers");
  await name(ben.email, "testers");
  await joinedOn(ben, "2027-03-01T00:00:00Z");
  await set({ groups: ["testers"], months: 3 });
  const april = at("2027-04-20T00:00:00Z");
  expect(await getMembership(april, sam)).toMatchObject({ state: "free", until: "2027-05-10T00:00:00.000Z" });
  expect(await getMembership(april, ben)).toMatchObject({ state: "free", until: "2027-06-01T00:00:00.000Z" });
  expect(await getMembership(at("2027-05-11T00:00:00Z"), sam)).toMatchObject({ state: "ended" });
  await set({ groups: ["testers"], months: 6 }, "2027-04-20T00:00:00Z");
  expect(await getMembership(april, sam)).toMatchObject({ until: "2027-08-10T00:00:00.000Z" });
});

it("starts afresh when it is given again after it ran out", async () => {
  const id = await name(sam.email, "testers");
  await set({ people: [id], months: 3 });
  await set({ people: [id], months: 3 }, "2028-01-15T00:00:00Z");
  const february = at("2028-02-01T00:00:00Z");
  expect(await getMembership(february, sam)).toMatchObject({ state: "free", until: "2028-04-15T00:00:00.000Z" });
});

it("gives the first lifters their months, and nobody who joins later", async () => {
  await joinedOn(ben, "2027-02-11T00:00:00Z");
  const early = { joined_before: "2027-02-10T00:00:00Z", months: 3 };
  expect((await set(early)).headline).toBe("Free for everyone who joined before 2027-02-10.");
  expect(await getMembership(at("2027-02-12T00:00:00Z"), sam)).toMatchObject({ state: "free" });
  expect(await getMembership(at("2027-02-12T00:00:00Z"), ben)).toEqual(NONE);
  // The longest of several wins.
  const id = await name(sam.email, "family");
  await set({ people: [id], months: null });
  expect(await getMembership(at("2027-02-12T00:00:00Z"), sam)).toMatchObject({ state: "free", until: null });
});

it("shows a subscription that runs before free access, and free access before one that ended", async () => {
  const id = await name(sam.email, "family");
  await set({ people: [id], months: null });
  const now = database.deps.now().getTime();
  const signed = transaction(
    { signed: new Date(now), expires: new Date(now + 86_400_000) },
    { offerType: undefined, offerDiscountType: undefined },
  );
  const proof = await readProof(testAppStore, { transaction: signed, renewal: null });
  if (isFailure(proof)) {
    throw new Error("the test App Store reads its own purchase");
  }
  await saveMembership(database.deps, sam, proof);
  expect(await getMembership(database.deps, sam)).toMatchObject({ state: "paying", plan: "yearly" });
  const after = { ...database.deps, now: () => new Date(now + 2 * 86_400_000) };
  expect(await getMembership(after, sam)).toEqual({ ...NONE, state: "free" });
});

it("goes when the person is forgotten", async () => {
  const id = await name(sam.email, "family");
  await set({ people: [id], months: 12 });
  await call("save_people", { people: [{ id }], forget: true });
  expect(await database.deps.db.select().from(freeAccess)).toEqual([]);
});

it("refuses a group nobody is in, an ask that names no one, and anyone but the developer", async () => {
  expect((await call("set_free_access", { groups: ["familly"], months: 3 })).isError).toBe(true);
  expect((await call("set_free_access", { months: 3 })).isError).toBe(true);
  expect((await call("set_free_access", { joined_before: "2027-01-01T00:00:00Z" })).isError).toBe(true);
  const asSam = await call("set_free_access", {}, { as: sam.athleteId });
  expect(asSam.content[0]?.text).toMatch(/^No tool named/);
});
