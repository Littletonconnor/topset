// What a connection may see and what a bad call gets back. Scopes decide which
// tools are listed and callable; every mistake is a tool error with a code and
// a fix the model can act on, never a protocol error.
import { and, eq } from "drizzle-orm";
import { ConnectionID, ExerciseID } from "@topset/schema/ids.ts";
import { GetExerciseProgressOutput } from "@topset/schema/mcp/readTraining.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetTrainingSummaryOutput } from "@topset/schema/mcp/readSummary.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { sessionExercises } from "../src/db/sessions.ts";
import { aiConnections } from "../src/db/connections.ts";
import { mcpHandler } from "../src/mcp/server.ts";
import { aiCaller, userCaller } from "../src/services/caller.ts";
import { devConnectionId } from "../src/services/connections.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase, SEED_NOW } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import type { ToolResult } from "./mcpClient.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);
const claude = {
  connectionId: ConnectionID.parse("con_01JQ0000000000000000000001"),
  name: "Claude",
  autoAccept: "off",
  saveReports: true,
} as const;
const trainingOnly = aiCaller(athleteId, { ...claude, scopes: ["training:read"] });
const withHealth = aiCaller(athleteId, { ...claude, scopes: ["training:read", "health:read"] });

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  // The connection the callers below share; the read limit is kept on its row.
  const lifter = userCaller(athleteId).actor;
  await database.deps.db.insert(aiConnections).values({
    id: claude.connectionId,
    athleteId,
    createdBy: lifter,
    updatedBy: lifter,
    client: "claude",
    displayName: claude.name,
    oauthClientId: "client_access_test",
    scopes: ["training:read", "health:read"],
  });
});

afterAll(async () => database.drop());

const Issues = z.object({ issues: z.array(z.object({ path: z.string(), message: z.string() })) });
const Suggestions = z.object({ suggestions: z.array(z.object({ id: z.string() })) });
const summaryOf = (result: ToolResult) => GetTrainingSummaryOutput.parse(result.structuredContent);
const asHealth = () => mcpAs(database.deps, withHealth);

/** The error a failed call returns, checked to carry the code and a fix. */
function errorOf(result: ToolResult, code: string) {
  expect(result.isError).toBe(true);
  expect(result.structuredContent).toBeUndefined();
  const { error } = ToolError.parse(JSON.parse(result.content[0]?.text ?? "null"));
  expect(error.code).toBe(code);
  expect(error.fix.length).toBeGreaterThan(0);
  return error;
}

describe("scopes", () => {
  it("hides get_readiness from a connection without health:read, and refuses a call to it", async () => {
    const mcp = mcpAs(database.deps, trainingOnly);
    expect((await mcp.listTools()).map((tool) => tool.name)).not.toContain("get_readiness");
    errorOf(await mcp.call("get_readiness"), "scope_missing");
  });

  it("leaves recovery out of the summary without health:read, and says why when asked for it", async () => {
    const mcp = mcpAs(database.deps, trainingOnly);
    expect(summaryOf(await mcp.call("get_training_summary")).recovery).toBeNull();
    const asked = summaryOf(await mcp.call("get_training_summary", { include_recovery: true }));
    expect(asked.recovery).toBeNull();
    expect(asked.caveats).toContain("Recovery is left out: this connection wasn't granted health:read.");
  });

  it("includes recovery by default with health:read, and leaves it out on request", async () => {
    const mcp = mcpAs(database.deps, withHealth);
    expect((await mcp.listTools()).map((tool) => tool.name)).toContain("get_readiness");
    expect(summaryOf(await mcp.call("get_training_summary")).recovery).not.toBeNull();
    expect(summaryOf(await mcp.call("get_training_summary", { include_recovery: false })).recovery).toBeNull();
  });

  it("says which connection is asking in get_athlete", async () => {
    const out = GetAthleteOutput.parse(
      (await mcpAs(database.deps, trainingOnly).call("get_athlete")).structuredContent,
    );
    expect(out.connection).toMatchObject({ name: "Claude", scopes: ["training:read"] });
  });
});

describe("mistakes come back as tool errors", () => {
  it("names the field when the input breaks the schema", async () => {
    const error = errorOf(await asHealth().call("get_readiness", { days: 99 }), "invalid_input");
    expect(Issues.parse(error.details).issues[0]?.path).toBe("days");
  });

  it("refuses fields the tool does not take", async () => {
    const error = errorOf(await asHealth().call("get_athlete", { verbose: true }), "invalid_input");
    expect(error.message).toMatch(/verbose/);
  });

  it("suggests real exercises for a mistyped id", async () => {
    const error = errorOf(
      await asHealth().call("get_exercise_progress", { exercise_id: "back-squatt" }),
      "unknown_exercise",
    );
    expect(Suggestions.parse(error.details).suggestions.map((s) => s.id)).toContain("back-squat");
  });

  it("refuses a cursor this server did not issue", async () => {
    const error = errorOf(await asHealth().call("get_sessions", { cursor: "not-a-cursor" }), "invalid_input");
    expect(error.message).toMatch(/cursor/);
  });

  it("answers not_found for a block that does not exist", async () => {
    const error = errorOf(await asHealth().call("get_training_summary", { period: "last_block" }), "not_found");
    expect(error.fix).toMatch(/last_28_days/);
  });

  it("answers an unknown tool with an error result, not a protocol error", async () => {
    const result = await asHealth().call("get_everything");
    expect(result.isError).toBe(true);
    expect(result.content[0]?.text).toMatch(/tools\/list/);
  });
});

describe("deleted rows", () => {
  it("leave a soft-deleted exercise entry out of progress and session reads", async () => {
    await database.deps.db
      .update(sessionExercises)
      .set({ deletedAt: new Date() })
      .where(
        and(eq(sessionExercises.athleteId, athleteId), eq(sessionExercises.exerciseId, ExerciseID.parse("leg-press"))),
      );
    const progress = await asHealth().call("get_exercise_progress", { exercise_id: "leg-press" });
    expect(GetExerciseProgressOutput.parse(progress.structuredContent).sessions_total).toBe(0);
    const sessions = await asHealth().call("get_sessions", { exercise_id: "leg-press" });
    expect(sessions.structuredContent?.sessions).toEqual([]);
    const summary = summaryOf(await asHealth().call("get_training_summary", { period: "last_28_days" }));
    expect(summary.lifts.map((lift) => lift.exercise.id)).not.toContain("leg-press");
  });
});

/** A tools/list request straight to the handler. */
const listTools = () =>
  new Request("http://test/v1", {
    method: "POST",
    headers: { "content-type": "application/json", accept: "application/json, text/event-stream" },
    body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "tools/list", params: {} }),
  });

describe("connections", () => {
  it("refuses the lifter's own sign-in outside dev, and a revoked Dev connection, with 403", async () => {
    const lifter = userCaller(athleteId);
    expect((await mcpHandler(database.deps)(listTools(), lifter)).status).toBe(403);
    const dev = mcpHandler(database.deps, { devSignIn: true });
    expect((await dev(listTools(), lifter)).status).toBe(200);
    await database.deps.db
      .update(aiConnections)
      .set({ revokedAt: SEED_NOW })
      .where(eq(aiConnections.id, devConnectionId(lifter)));
    expect((await dev(listTools(), lifter)).status).toBe(403);
  });
});
