// The home_check prompt the lifter's AI app schedules, and the
// topset://insight-templates resource it reads (RFC 0016, parts 5 and 6).
import type { Scope } from "@topset/schema/audit.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const as = async (scopes?: readonly Scope[]) =>
  mcpAs(database.deps, await connectAi(database.deps, athleteId, scopes === undefined ? {} : { scopes }));

const Text = z.object({ text: z.string() });
const Prompt = z.object({ messages: z.array(z.object({ content: Text })) });
const Contents = z.object({ contents: z.array(Text) });

describe("home_check", () => {
  it("ends at once when nothing is due, and says so without home:write", async () => {
    const full = Prompt.parse(await (await as()).rpc("prompts/get", { name: "home_check", arguments: {} }));
    expect(full.messages[0]?.content.text).toContain("If due is empty, stop");
    const reader = Prompt.parse(await (await as(["training:read"])).rpc("prompts/get", { name: "home_check", arguments: {} }));
    expect(reader.messages[0]?.content.text).toContain("can't post to Home");
  });

  it("serves the templates resource with every kind", async () => {
    const read = Contents.parse(await (await as()).rpc("resources/read", { uri: "topset://insight-templates" }));
    expect(read.contents[0]?.text).toContain("| recommendation | Next step |");
    expect(read.contents[0]?.text).toContain("| question | Ask |");
  });
});
