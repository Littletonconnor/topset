// Replays the fifty coaching asks in coachingAsks.json against a seeded server:
// each ask's tool calls, in order, as the lifter's AI would make them. Every
// call must succeed, so an MCP change that breaks an ask fails here. With
// COACHING_TRANSCRIPT=<file> it also writes every reply beside the ask's
// checklist, for a thread to score each answer 1–5 before and after a change.
// Topset runs no model: the scoring is a person's or their own AI's job.
import { readFileSync } from "node:fs";
import { writeFile } from "node:fs/promises";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { z } from "zod";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedStalled } from "../scripts/seeds/stalled.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { SEED_NOW, createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

const Call = z.strictObject({ tool: z.string(), args: z.record(z.string(), z.unknown()).default({}) });
const Ask = z.strictObject({
  n: z.number().int(),
  seed: z.enum(["week3", "stalled"]),
  ask: z.string(),
  calls: z.array(Call).min(1),
  excellent: z.array(z.string()).min(1),
});
const asksFile: unknown = JSON.parse(readFileSync(new URL("coachingAsks.json", import.meta.url), "utf8"));
const ASKS = z.object({ asks: z.array(Ask).min(50) }).parse(asksFile).asks;
const scoresFile: unknown = JSON.parse(readFileSync(new URL("coachingScores.json", import.meta.url), "utf8"));
const Score = z.number().int().min(1).max(5);
const Run = z.strictObject({ date: z.iso.date(), change: z.string().min(1), scores: z.array(Score).min(50) });
const RUNS = z.object({ runs: z.array(Run).min(1) }).parse(scoresFile).runs;
const SEEDS = { week3: seedWeek3, stalled: seedStalled };
/** Past the 10-writes-a-minute limit between asks, as a real conversation would be. */
const ASK_GAP_MS = 61_000;
const transcript: string[] = [];

const isRecord = (value: unknown): value is Record<string, unknown> =>
  typeof value === "object" && value !== null && !Array.isArray(value);

/** A "$tool.path" value is that field of the tool's latest reply. */
function resolved(value: unknown, replies: ReadonlyMap<string, unknown>): unknown {
  if (typeof value === "string" && value.startsWith("$")) {
    const [tool = "", ...path] = value.slice(1).split(".");
    return path.reduce<unknown>((at, key) => (isRecord(at) ? at[key] : undefined), replies.get(tool));
  }
  if (Array.isArray(value)) {
    return value.map((item) => resolved(item, replies));
  }
  if (isRecord(value)) {
    return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, resolved(item, replies)]));
  }
  return value;
}

/** Writes that take no idempotency key. */
const KEYLESS = new Set(["withdraw_proposal"]);

/** The args as sent: placeholders filled, and a write's idempotency key fixed per ask and call. */
function argsFor(call: z.infer<typeof Call>, at: { n: number; index: number; replies: Map<string, unknown> }) {
  const filled = resolved(call.args, at.replies);
  if (!isRecord(filled)) {
    return {};
  }
  return "reason" in filled && !("idempotency_key" in filled) && !KEYLESS.has(call.tool)
    ? { ...filled, idempotency_key: `ask-${at.n}-${at.index}` }
    : filled;
}

const shortened = (text: string): string => (text.length > 2400 ? `${text.slice(0, 2400)} …` : text);

for (const seed of ["week3", "stalled"] as const) {
  // In order: a later ask undoes or withdraws what an earlier one wrote.
  describe(`coaching asks on the ${seed} lifter`, { shuffle: false }, () => {
    let database: TestDatabase;
    let served: Served;
    let now = SEED_NOW.getTime();
    const lifter = { id: seededAthleteId(1), name: "Sam" };
    const replies = new Map<string, unknown>();
    const ai = () => mcpOverHttp(served.url, devToken(lifter.id));

    beforeAll(async () => {
      database = await createTestDatabase();
      await SEEDS[seed](database.deps, lifter);
      served = await serveApp({ ...database.deps, now: () => new Date(now) });
    });
    afterAll(async () => {
      await served.close();
      await database.drop();
    });

    for (const ask of ASKS.filter((item) => item.seed === seed)) {
      it(`${ask.n}. ${ask.ask}`, async () => {
        now += ASK_GAP_MS;
        const lines = [`## ${ask.n}. ${ask.ask} (${seed})`, "", ...ask.excellent.map((item) => `- [ ] ${item}`), ""];
        // One call at a time: a later call reads an earlier reply.
        await ask.calls.reduce(async (before, call, index) => {
          await before;
          const args = argsFor(call, { n: ask.n, index, replies });
          const reply = await ai().call(call.tool, args);
          const text = reply.content[0]?.text ?? "";
          lines.push(`${call.tool} ${JSON.stringify(args)}`, "", "```json", shortened(text), "```", "");
          expect(reply.isError ?? false, `${call.tool}: ${text}`).toBe(false);
          replies.set(call.tool, reply.structuredContent);
        }, Promise.resolve());
        transcript[ask.n] = lines.join("\n");
      });
    }
  });
}

it("the latest scored run covers every ask, and an earlier one the asks there were", () => {
  expect(RUNS.at(-1)?.scores).toHaveLength(ASKS.length);
  expect(RUNS.every((run) => run.scores.length <= ASKS.length)).toBe(true);
});

afterAll(async () => {
  const file = process.env.COACHING_TRANSCRIPT;
  if (file !== undefined && file !== "") {
    await writeFile(file, `# Coaching asks, replayed\n\n${transcript.filter(Boolean).join("\n")}`);
  }
});
