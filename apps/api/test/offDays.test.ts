// Off days end to end: the lifter tells their AI they slept badly or are sick,
// the AI proposes a dated change to that day, the lifter accepts it, and only
// that day changes. The program's targets for next week stay as they were.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { isFailure } from "../src/services/failures.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

let database: TestDatabase;
let ai: Caller;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
// The week3 seed's today is Tuesday 15 Dec, week 3: Lower A.
const TODAY = "2026-12-15";

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  ai = await connectAi(database.deps, athleteId);
});

afterAll(async () => database.drop());

const program = async () => okOf(await mcp().call("get_program", {}), GetProgramOutput);

async function proposeAndAccept(args: Readonly<Record<string, unknown>>, reason: string) {
  const out = okOf(
    await mcp().call("propose_session_adjustment", { ...args, ...write(reason) }),
    ProposeSessionAdjustmentOutput,
  );
  const accepted = await acceptProposal(database.deps, lifter, { id: out.proposal.id });
  expect(isFailure(accepted)).toBe(false);
  return out;
}

describe("an off day", () => {
  it("makes today lighter and leaves next week's targets alone", async () => {
    const before = await program();
    const out = await proposeAndAccept(
      {
        date: TODAY,
        changes: [
          { op: "scale_load", pct: -10 },
          { op: "change_sets", delta: -1 },
        ],
      },
      "Zero sleep, lighter day",
    );
    expect(out.proposal.title).toBe("Lower A on Tue 15 Dec: 2 changes");
    const after = await program();
    expect(after.adjusted.filter((day) => day.day_key === "lower-a")).toEqual([
      {
        week: 3,
        day_key: "lower-a",
        name: "Lower A",
        planned_on: TODAY,
        runs_on: TODAY,
        display: "Every exercise: load −10%; Every exercise: 1 set fewer",
        reason: "Zero sleep, lighter day",
        by: "Claude",
      },
    ]);
    expect(after.days).toEqual(before.days);
    expect(after.program.version).toBe(before.program.version);
  });

  it("turns a day into a rest day, which no longer counts as planned", async () => {
    const out = await proposeAndAccept({ date: "2026-12-17", changes: [{ op: "skip_day" }] }, "Sick, resting Thursday");
    expect(out.diff.items).toEqual([
      { kind: "skipped", where: "Upper B · rest day", slot_key: null, from: "Upper B", to: null },
    ]);
    const rest = (await program()).adjusted.find((day) => day.day_key === "upper-b");
    expect(rest).toMatchObject({ planned_on: "2026-12-17", runs_on: null, display: "Rest day" });
  });

  it("moves a day later in the week, where the plan now expects it", async () => {
    await proposeAndAccept(
      { date: "2026-12-18", changes: [{ op: "move_day", to: "2026-12-19" }] },
      "Busy Friday, Lower B on Saturday",
    );
    const moved = (await program()).adjusted.find((day) => day.day_key === "lower-b");
    expect(moved).toMatchObject({ planned_on: "2026-12-18", runs_on: "2026-12-19", display: "Moved to Sat 19 Dec" });
  });
});

const mcp = () => mcpAs(database.deps, ai);

const sessions = async (args: Readonly<Record<string, unknown>>) =>
  okOf(await mcp().call("get_sessions", args), GetSessionsOutput);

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

describe("off-day checks", () => {
  it("keeps a rest day on its own", async () => {
    const changes = [{ op: "skip_day" }, { op: "scale_load", pct: -10 }];
    const error = errorOf(
      await mcp().call("propose_session_adjustment", { date: "2026-12-21", changes, ...write() }),
      "invalid_input",
    );
    expect(error.message).toContain("skip_day");
  });

  it("keeps a moved day inside its week", async () => {
    const changes = [{ op: "move_day", to: "2026-12-22" }];
    const error = errorOf(
      await mcp().call("propose_session_adjustment", { date: "2026-12-18", changes, ...write() }),
      "invalid_input",
    );
    expect(error.message).toBe("2026-12-22 is in another program week.");
  });

  it("never moves a day into the past", async () => {
    const changes = [{ op: "move_day", to: "2026-12-14" }];
    const error = errorOf(
      await mcp().call("propose_session_adjustment", { date: TODAY, changes, ...write() }),
      "invalid_input",
    );
    expect(error.message).toBe("Can't move the session to 2026-12-14.");
  });
});
