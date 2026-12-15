// Off days read back: after the lifter accepts a lighter day, a rest day and a
// moved day, get_sessions lists them beside the week's sessions, with their
// dates and the lifter's words, so the AI sees why a session is missing.
import { GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { isFailure } from "../src/services/failures.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

let database: TestDatabase;
let ai: Caller;
const athleteId = seededAthleteId(1);
// The week3 seed's today is Tuesday 15 Dec, week 3: Lower A.
const TODAY = "2026-12-15";

const mcp = () => mcpAs(database.deps, ai);

async function proposeAndAccept(args: Readonly<Record<string, unknown>>, reason: string) {
  const out = okOf(
    await mcp().call("propose_session_adjustment", { ...args, ...write(reason) }),
    ProposeSessionAdjustmentOutput,
  );
  const accepted = await acceptProposal(database.deps, userCaller(athleteId), { id: out.proposal.id });
  expect(isFailure(accepted)).toBe(false);
}

const sessions = async (args: Readonly<Record<string, unknown>>) =>
  okOf(await mcp().call("get_sessions", args), GetSessionsOutput);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  ai = await connectAi(database.deps, athleteId);
  const lighter = [
    { op: "scale_load", pct: -10 },
    { op: "change_sets", delta: -1 },
  ];
  await proposeAndAccept({ date: TODAY, changes: lighter }, "Zero sleep, lighter day");
  await proposeAndAccept({ date: "2026-12-17", changes: [{ op: "skip_day" }] }, "Sick, resting Thursday");
  await proposeAndAccept(
    { date: "2026-12-18", changes: [{ op: "move_day", to: "2026-12-19" }] },
    "Busy Friday, Lower B on Saturday",
  );
});

afterAll(async () => database.drop());

describe("reading the week back", () => {
  it("lists this week's lighter, rest and moved days beside the sessions, with their reasons", async () => {
    const out = await sessions({ period: { from: TODAY, to: "2026-12-20" } });
    expect(out.adjusted.map((day) => [day.day_key, day.planned_on, day.runs_on, day.reason])).toEqual([
      ["lower-a", TODAY, TODAY, "Zero sleep, lighter day"],
      ["upper-b", "2026-12-17", null, "Sick, resting Thursday"],
      ["lower-b", "2026-12-18", "2026-12-19", "Busy Friday, Lower B on Saturday"],
    ]);
  });

  it("finds a moved day by its new date", async () => {
    const out = await sessions({ period: { from: "2026-12-19", to: "2026-12-19" } });
    expect(out.adjusted.map((day) => day.day_key)).toEqual(["lower-b"]);
  });

  it("leaves them out of a period before them and of one lift's sessions", async () => {
    expect((await sessions({ period: { from: "2026-12-01", to: "2026-12-14" } })).adjusted).toEqual([]);
    expect((await sessions({ period: { from: TODAY, to: "2026-12-20" }, exercise_id: "back-squat" })).adjusted).toEqual(
      [],
    );
  });
});
