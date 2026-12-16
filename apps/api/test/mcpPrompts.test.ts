// What a client gets besides tools: the server instructions at connect, the
// nine prompts, lift completion for "Why am I stuck on…", and the five
// resources. Prompts and resources follow the connection's scopes like tools.
import catalogFile from "@topset/catalog/exercises.json" with { type: "json" };
import type { Scope } from "@topset/schema/audit.ts";
import { PROMPTS } from "@topset/schema/mcp/prompts.ts";
import { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";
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

const Prompts = z.object({ prompts: z.array(z.object({ name: z.string(), title: z.string() })) });
const Prompt = z.object({
  messages: z.array(
    z.object({ role: z.literal("user"), content: z.object({ type: z.literal("text"), text: z.string() }) }),
  ),
});
const Resources = z.object({ resources: z.array(z.object({ uri: z.string(), mimeType: z.string() })) });
const Contents = z.object({ contents: z.array(z.object({ uri: z.string(), mimeType: z.string(), text: z.string() })) });

const promptText = async (mcp: Awaited<ReturnType<typeof as>>, name: string, args: Record<string, string> = {}) =>
  Prompt.parse(await mcp.rpc("prompts/get", { name, arguments: args })).messages[0]?.content.text ?? "";
const read = async (mcp: Awaited<ReturnType<typeof as>>, uri: string) =>
  Contents.parse(await mcp.rpc("resources/read", { uri })).contents[0]?.text ?? "";

describe("connecting", () => {
  it("sends the voice rules as server instructions", async () => {
    const init = await (
      await as()
    ).rpc("initialize", {
      protocolVersion: "2025-06-18",
      capabilities: {},
      clientInfo: { name: "test", version: "1" },
    });
    const { instructions, capabilities } = z
      .object({ instructions: z.string(), capabilities: z.record(z.string(), z.unknown()) })
      .parse(init);
    expect(instructions).toContain("load × reps @ RPE");
    expect(instructions).toContain("topset://glossary");
    expect(Object.keys(capabilities)).toEqual(expect.arrayContaining(["tools", "resources", "prompts", "completions"]));
  });

  it("names no in-chat app on any tool: results are text and structured data", async () => {
    const tools = await (await as()).listTools();
    expect(tools.filter((tool) => "_meta" in tool).map((tool) => tool.name)).toEqual([]);
  });
});

describe("prompts", () => {
  it("lists all nine in order with every scope", async () => {
    const { prompts } = Prompts.parse(await (await as()).rpc("prompts/list"));
    expect(prompts.map((prompt) => prompt.name)).toEqual(PROMPTS.map((prompt) => prompt.name));
    expect(prompts.map((prompt) => prompt.title)).toContain("Build me a program");
  });

  it("leaves out Build me a program without program:propose, and check-ins say they can't save", async () => {
    const mcp = await as(["training:read"]);
    const { prompts } = Prompts.parse(await mcp.rpc("prompts/list"));
    expect(prompts.map((prompt) => prompt.name)).not.toContain("build_program");
    const text = await promptText(mcp, "weekly_check_in");
    expect(text).toContain("can't save reports");
    expect(text).not.toContain("save_report");
  });

  it("the weekly check-in reads with series and ends with save_report", async () => {
    const text = await promptText(await as(), "weekly_check_in");
    expect(text).toContain("get_training_summary for last_week with series: true");
    expect(text).toContain('save_report with kind "weekly"');
  });

  it("names the lift for Why am I stuck, from an id or a name", async () => {
    const mcp = await as();
    expect(await promptText(mcp, "why_stuck", { lift: "barbell-bench-press" })).toMatch(
      /^Why am I stuck on Barbell Bench Press \(barbell-bench-press\)\?/,
    );
    expect(await promptText(mcp, "why_stuck", { lift: "back squat" })).toContain("Back Squat (back-squat)");
  });

  it("puts the lifter's focus into Build me a program", async () => {
    const text = await promptText(await as(), "build_program", { focus: "bigger bench, 4 days a week" });
    expect(text).toMatch(/^Build me a training program for this: bigger bench, 4 days a week\./);
    expect(text).toContain("validate_program");
  });

  it("gives Build me a program every weekly range validate_program checks", async () => {
    const text = await promptText(await as(), "build_program", {});
    expect(text).toContain("Chest, back, quads and hamstrings 10\u201320 each.");
    expect(text).toContain("Shoulders 16\u201352");
    expect(text).toContain("Arms 16\u201336");
    expect(text).toContain("Calves 8\u201316.");
    expect(text).toContain("session_minutes");
  });

  it("completes lift names as the lifter types", async () => {
    const result = await (
      await as()
    ).rpc("completion/complete", {
      ref: { type: "ref/prompt", name: "why_stuck" },
      argument: { name: "lift", value: "back squ" },
    });
    const { completion } = z.object({ completion: z.object({ values: z.array(z.string()) }) }).parse(result);
    expect(completion.values[0]).toBe("Back Squat");
  });
});

describe("scope prompts", () => {
  it("scopes Adjust today to one dated day, in the lifter's words", async () => {
    const text = await promptText(await as(), "adjust_today", {
      note: "zero sleep, keep it light",
      date: "2026-12-15",
      day_key: "lower-a",
    });
    expect(text).toMatch(
      /^Adjust my session on 2026-12-15, that day only\. In my words: "zero sleep, keep it light"\./,
    );
    expect(text).toContain("propose_session_adjustment, date 2026-12-15. Use day_key lower-a.");
    expect(text).toContain("get_readiness");
    expect(text).toContain("Don't change the program for one day.");
  });

  it("asks what happened when the lifter gave no words, and reads no recovery without health:read", async () => {
    const text = await promptText(await as(["training:read", "program:propose"]), "adjust_today");
    expect(text).toMatch(/^Adjust my session today, that day only\. Ask me what happened/);
    expect(text).not.toContain("get_readiness");
  });

  it("names the exercise for Change this exercise, and the version for Change my program", async () => {
    const mcp = await as();
    const exercise = await promptText(mcp, "change_exercise", { exercise_id: "back-squat", note: "knee hurts" });
    expect(exercise).toMatch(/^Change Back Squat \(back-squat\) in my session today, that day only\./);
    const program = await promptText(mcp, "change_program", { note: "more back work", program_id: "prg_x" });
    expect(program).toContain("propose_program_change against the version you read");
    expect(program).toContain("Use program_id prg_x.");
  });

  it("leaves the scope prompts out without program:propose", async () => {
    const { prompts } = Prompts.parse(await (await as(["training:read"])).rpc("prompts/list"));
    expect(prompts.map((prompt) => prompt.name)).not.toContain("adjust_today");
  });
});

describe("resources", () => {
  it("lists the six, and hides the profile without training:read", async () => {
    const all = Resources.parse(await (await as()).rpc("resources/list")).resources.map((r) => r.uri);
    expect(all.toSorted()).toEqual([
      "topset://athlete",
      "topset://exercises",
      "topset://glossary",
      "topset://insight-templates",
      "topset://methodology",
      "topset://schema/program",
    ]);
    const notesOnly = Resources.parse(await (await as(["notes:write"])).rpc("resources/list")).resources;
    expect(notesOnly.map((r) => r.uri)).not.toContain("topset://athlete");
  });

  it("reads the glossary, the methodology, the program schema and the catalog", async () => {
    const mcp = await as();
    expect(await read(mcp, "topset://glossary")).toContain("e1RM = load × (1 + (reps + RIR) / 30)");
    expect(await read(mcp, "topset://methodology")).toContain("## A lift Topset doesn't know yet");
    const schema = z.object({ type: z.literal("object"), properties: z.record(z.string(), z.unknown()) });
    expect(Object.keys(schema.parse(JSON.parse(await read(mcp, "topset://schema/program"))).properties)).toContain(
      "days",
    );
    const catalog = z.object({ exercises: z.array(z.object({ id: z.string(), name: z.string() })) });
    const { exercises } = catalog.parse(JSON.parse(await read(mcp, "topset://exercises")));
    expect(exercises).toHaveLength(catalogFile.exercises.length);
    expect(exercises).toContainEqual(expect.objectContaining({ id: "back-squat", name: "Back Squat" }));
  });

  it("reads the profile as get_athlete returns it", async () => {
    const mcp = await as();
    const profile = GetAthleteOutput.parse(JSON.parse(await read(mcp, "topset://athlete")));
    const tool = GetAthleteOutput.parse((await mcp.call("get_athlete")).structuredContent);
    expect(profile.headline).toBe(tool.headline);
  });
});
