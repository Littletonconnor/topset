// Choosing who gets what: the developer names people and groups, turns a
// feature on for them, and each lifter's phone hears only its own answer.
import { FeatureList } from "@topset/schema/features.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import {
  ListFeaturesOutput,
  ListPeopleOutput,
  SavePeopleOutput,
  SetFeatureOutput,
} from "@topset/schema/mcp/developerPeople.ts";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { featureTargets, namedPeople } from "../src/db/people.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { featuresOf, placeIn100 } from "../src/services/features.ts";
import { ulid } from "../src/services/ids.ts";
import { targetsOf } from "../src/services/people.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const connor = seededAthleteId(1);
const sam = { ...userCaller(seededAthleteId(2)), email: "sam@example.com" };
const ben = { ...userCaller(seededAthleteId(3)), email: "ben@example.com" };
let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: connor, name: "Connor" });
  await seedWeek3(database.deps, { id: sam.athleteId, name: "Sam Kim" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
  served = await serveApp(database.deps);
});

beforeEach(async () => {
  await database.deps.db.delete(featureTargets);
  await database.deps.db.delete(namedPeople);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

async function call(tool: string, args: Record<string, unknown> = {}, as = connor) {
  return mcpAs(database.deps, await connectAi(database.deps, as), { developers: [connor] }).call(tool, args);
}
const save = async (args: Record<string, unknown>) =>
  SavePeopleOutput.parse((await call("save_people", args)).structuredContent);
const give = async (args: Record<string, unknown>) =>
  SetFeatureOutput.parse((await call("set_feature", { feature: "paywall", ...args })).structuredContent);
const has = async (caller: typeof sam) => (await featuresOf(database.deps, caller)).includes("paywall");

describe("naming people", () => {
  it("names someone by email before they join, and ties them to their account when they do", async () => {
    const { people } = await save({ people: [{ email: " Sam@Example.com " }], add_to: ["family"] });
    expect(people).toMatchObject([{ email: "sam@example.com", lifter_id: null, name: null, groups: ["family"] }]);

    const targets = ["everyone", "group:family", `person:${people[0]?.id}`];
    expect(await targetsOf(database.deps, sam)).toEqual(targets);
    expect(await targetsOf(database.deps, ben)).toEqual(["everyone"]);
    // Tied now, so another email or none at all keeps them.
    expect(await targetsOf(database.deps, { ...sam, email: "new@example.com" })).toEqual(targets);
    // And whoever signs in with the old email later is someone else.
    expect(await targetsOf(database.deps, { ...ben, email: "sam@example.com" })).toEqual(["everyone"]);

    const listed = ListPeopleOutput.parse((await call("list_people")).structuredContent);
    expect(listed).toMatchObject({ headline: "1 named, 1 joined.", people: [{ name: "Sam Kim" }], lifters: [] });
  });

  it("finds a lifter by name, for someone whose email Apple hides", async () => {
    const found = ListPeopleOutput.parse((await call("list_people", { find: "sam" })).structuredContent);
    expect(found.lifters.map((lifter) => lifter.name)).toEqual(["Sam Kim"]);
    await save({ people: [{ lifter_id: found.lifters[0]?.lifter_id }], add_to: ["testers"] });
    expect(await targetsOf(database.deps, sam)).toContain("group:testers");
    expect((await call("list_people", { find: "%%" })).structuredContent).toMatchObject({ lifters: [] });
  });

  it("adds to and takes out of groups, names nobody twice, and forgets", async () => {
    const people = [{ email: sam.email }, { email: ben.email }, { email: ben.email }];
    await save({ people, add_to: ["family", "testers"] });
    const again = await save({ people: [{ email: sam.email }], take_out_of: ["testers"] });
    expect(again.people.map((person) => person.groups)).toEqual([["family"]]);
    expect(await database.deps.db.select().from(namedPeople)).toHaveLength(2);

    const { id } = again.people[0] ?? {};
    await give({ people: [id] });
    expect(await save({ people: [{ id }], forget: true })).toEqual({ headline: "Forgot 1 person.", people: [] });
    expect(await has(sam)).toBe(false);
    expect(await database.deps.db.select().from(featureTargets)).toEqual([]);
  });

  it("refuses a person or lifter it doesn't know", async () => {
    expect((await call("save_people", { people: [{ id: `per_${ulid()}` }] })).isError).toBe(true);
    expect((await call("save_people", { people: [{ lifter_id: `ath_${ulid()}` }] })).isError).toBe(true);
    expect((await call("save_people", { people: [{ email: "x@example.com" }], forget: true })).isError).toBe(true);
  });

  it("deleting an account removes the email they were invited by", async () => {
    const cal = { ...userCaller(seededAthleteId(4)), email: "cal@example.com" };
    await seedWeek3(database.deps, { id: cal.athleteId, name: "Cal" });
    const { people } = await save({ people: [{ email: cal.email }], add_to: ["family"] });
    await give({ people: [people[0]?.id] });
    await deleteAccount(database.deps, cal);
    expect(await database.deps.db.select().from(namedPeople)).toEqual([]);
    expect(await database.deps.db.select().from(featureTargets)).toEqual([]);
  });
});

describe("a feature", () => {
  it("is off until it is on for a person, a group or everyone, and off again at once", async () => {
    expect(await has(sam)).toBe(false);
    const { people } = await save({ people: [{ email: sam.email }], add_to: ["family"] });

    expect((await give({ people: [people[0]?.id] })).headline).toBe("paywall is on for 1 person.");
    expect([await has(sam), await has(ben)]).toEqual([true, false]);
    expect((await give({ groups: ["family"] })).headline).toBe("paywall is on for family.");
    expect([await has(sam), await has(ben)]).toEqual([true, false]);
    await give({ everyone: true });
    expect([await has(sam), await has(ben)]).toEqual([true, true]);
    expect((await give({})).headline).toBe("paywall is off.");
    expect([await has(sam), await has(ben)]).toEqual([false, false]);
  });

  it("reaches about one lifter in ten, and keeps them as the number rises", async () => {
    const lifters = Array.from({ length: 2000 }, () => AthleteID.parse(`ath_${ulid()}`));
    const places = lifters.map((lifter) => placeIn100("paywall", lifter));
    const inTen = places.filter((place) => place < 10).length;
    expect(inTen).toBeGreaterThan(130);
    expect(inTen).toBeLessThan(270);
    expect(lifters.map((lifter) => placeIn100("paywall", lifter))).toEqual(places);

    const place = placeIn100("paywall", sam.athleteId);
    await give({ percent: place });
    expect(await has(sam)).toBe(false);
    await give({ percent: place + 1 });
    expect(await has(sam)).toBe(true);
    const { features } = ListFeaturesOutput.parse((await call("list_features")).structuredContent);
    expect(features[0]).toMatchObject({ feature: "paywall", percent: place + 1, everyone: false });
  });

  it("refuses a group nobody is in", async () => {
    await give({ everyone: true });
    expect((await call("set_feature", { feature: "paywall", groups: ["familly"] })).isError).toBe(true);
    expect(await has(ben)).toBe(true);
  });

  it("is told to the lifter's own phone, on its own", async () => {
    await give({ everyone: true });
    const response = await fetch(`${served.url}/v1/features`, {
      headers: { authorization: `Bearer ${devToken(sam.athleteId)}` },
    });
    expect(FeatureList.parse(await response.json())).toEqual({ features: ["paywall"], oldest_build: 0 });
  });
});

const onForEveryone = async () => FeatureList.parse(await (await fetch(`${served.url}/features`)).json()).features;

it("a phone with no account hears only what is on for everyone", async () => {
  await save({ people: [{ email: sam.email }], add_to: ["family"] });
  await give({ groups: ["family"], percent: 100 });
  expect(await onForEveryone()).toEqual([]);
  await give({ everyone: true });
  expect(await onForEveryone()).toEqual(["paywall"]);
});

it("nobody but the developer finds these tools", async () => {
  const tools = ["list_people", "save_people", "list_features", "set_feature"];
  const answers = await Promise.all(tools.map(async (tool) => call(tool, {}, sam.athleteId)));
  expect(answers.map((answer) => answer.content[0]?.text.startsWith("No tool named"))).toEqual(tools.map(() => true));
});
