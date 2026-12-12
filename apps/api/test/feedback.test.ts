// Feedback from lifters: the app stores a message through the outbox's PUT,
// and only Topset's developer reads them, every lifter's, through list_feedback.
// Any other connection is never shown the tool and gets no answer from it.
import { ListFeedbackOutput } from "@topset/schema/mcp/readFeedback.ts";
import { ToolError } from "@topset/schema/mcp/envelope.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { FEEDBACK_PER_DAY, listFeedback } from "../src/services/feedback.ts";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { mcpAs } from "./mcpClient.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const connor = seededAthleteId(1);
const ana = seededAthleteId(2);
const ben = seededAthleteId(3);
/** Spends the day's limit, so the other tests never run into it, whatever their order. */
const cal = seededAthleteId(4);
/** Fills the day too, to resend the last message. */
const dan = seededAthleteId(5);
let serial = 0;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: connor, name: "Connor" });
  await seedWeek3(database.deps, { id: ana, name: "Ana" });
  await seedWeek3(database.deps, { id: ben, name: "Ben" });
  await seedWeek3(database.deps, { id: cal, name: "Cal" });
  await seedWeek3(database.deps, { id: dan, name: "Dan" });
  served = await serveApp(database.deps, undefined, { developers: [connor] });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

function message(body: string) {
  serial += 1;
  return {
    id: `fbk_01JQ00000000000000000${String(serial).padStart(5, "0")}`,
    body,
    app_version: "1.0 (42)",
    device: "iPhone17,1 · iOS 26.2",
    screen: "settings",
    sent_at: "2026-12-15T19:00:00.000Z",
  };
}

async function send(athlete: typeof connor, spec: { id: string }): Promise<Response> {
  return fetch(`${served.url}/v1/feedback/${spec.id}`, {
    method: "PUT",
    headers: { authorization: `Bearer ${devToken(athlete)}`, "content-type": "application/json" },
    body: JSON.stringify(spec),
  });
}

async function feedbackAs(athlete: typeof connor, args: Record<string, unknown> = {}) {
  const caller = await connectAi(database.deps, athlete);
  return mcpAs(database.deps, caller, { developers: [connor] }).call("list_feedback", args);
}

describe("sending feedback", () => {
  it("stores a message once, however often the outbox resends it", async () => {
    const spec = message("The rest timer kept running after I finished.");
    expect((await send(ana, spec)).status).toBe(204);
    expect((await send(ana, spec)).status).toBe(204);
    const result = await feedbackAs(connor);
    const { feedback } = ListFeedbackOutput.parse(result.structuredContent);
    expect(feedback.filter((item) => item.id === spec.id)).toHaveLength(1);
    expect(feedback.find((item) => item.id === spec.id)).toMatchObject({
      athlete_id: ana,
      body: spec.body,
      app_version: "1.0 (42)",
      screen: "settings",
      sent_at: spec.sent_at,
    });
  });

  it("refuses an empty message and an id that differs from the path", async () => {
    const blank = message("   ");
    expect((await send(ana, blank)).status).toBe(400);
    const spec = message("Fine words, wrong path.");
    const response = await fetch(`${served.url}/v1/feedback/${message("other").id}`, {
      method: "PUT",
      headers: { authorization: `Bearer ${devToken(ana)}`, "content-type": "application/json" },
      body: JSON.stringify(spec),
    });
    expect(response.status).toBe(400);
  });

  it(`takes ${FEEDBACK_PER_DAY} messages a day from one lifter, then answers 429`, async () => {
    // One after another, so each send counts the ones before it.
    const statuses = await Array.from({ length: FEEDBACK_PER_DAY + 1 }, (_, index) => index).reduce<Promise<number[]>>(
      async (previous, index) => [...(await previous), (await send(cal, message(`Message ${index}`))).status],
      Promise.resolve([]),
    );
    expect(statuses.at(-1)).toBe(429);
    expect(statuses.filter((status) => status === 204)).toHaveLength(FEEDBACK_PER_DAY);
  });

  it("answers a resend of the day's last stored message with 204, not 429", async () => {
    const specs = Array.from({ length: FEEDBACK_PER_DAY }, (_, index) => message(`Dan ${index}`));
    await specs.reduce<Promise<void>>(async (previous, spec) => {
      await previous;
      expect((await send(dan, spec)).status).toBe(204);
    }, Promise.resolve());
    expect((await send(dan, specs.at(-1) ?? message("unused"))).status).toBe(204);
    expect((await send(dan, message("One too many"))).status).toBe(429);
  });
});

describe("reading feedback", () => {
  // Tests run in a shuffled order, so this block sends its own messages.
  beforeAll(async () => {
    const sends = [ana, ben, ana, ben, ana, ben, ana, ben, ana, ben, ana, ben].map((athlete, index) => ({
      athlete,
      spec: message(`Reading ${index}`),
    }));
    const statuses = await Promise.all(sends.map(async ({ athlete, spec }) => (await send(athlete, spec)).status));
    if (statuses.some((status) => status !== 204)) {
      throw new Error(`feedback setup sends answered ${statuses.join(", ")}`);
    }
  });

  it("is for the developer only: other connections are never shown list_feedback, and calling it finds no tool", async () => {
    const caller = await connectAi(database.deps, ana);
    const client = mcpAs(database.deps, caller, { developers: [connor] });
    expect((await client.listTools()).map((tool) => tool.name)).not.toContain("list_feedback");
    const result = await client.call("list_feedback");
    expect(result.isError).toBe(true);
    expect(result.content[0]?.text).toContain("No tool named list_feedback");
  });

  it("lists every lifter's messages to the developer, newest first, and since leaves out what was seen", async () => {
    const first = ListFeedbackOutput.parse((await feedbackAs(connor, { limit: 100 })).structuredContent);
    const lifters = new Set(first.feedback.map((item) => item.athlete_id));
    expect([...lifters]).toEqual(expect.arrayContaining([ana, ben]));
    const since = first.feedback[0]?.received_at;
    const after = ListFeedbackOutput.parse((await feedbackAs(connor, { since })).structuredContent);
    expect(after.feedback).toEqual([]);
    expect(after.headline).toBe("No new feedback since then.");
  });

  it("pages with next_cursor without repeating a message", async () => {
    const page1 = ListFeedbackOutput.parse((await feedbackAs(connor, { limit: 5 })).structuredContent);
    expect(page1.next_cursor).not.toBeNull();
    const page2 = ListFeedbackOutput.parse(
      (await feedbackAs(connor, { limit: 5, cursor: page1.next_cursor })).structuredContent,
    );
    const ids = [...page1.feedback, ...page2.feedback].map((item) => item.id);
    expect(new Set(ids).size).toBe(10);
  });

  it("the service itself refuses a caller the server did not name as the developer", async () => {
    const caller = await connectAi(database.deps, ana);
    const refused = await listFeedback(database.deps, caller, { limit: 10 });
    expect(ToolError.parse(refused).error.code).toBe("not_owner");
  });
});
