// What a coaching AI needs back from a write, from the coaching evals run
// against the "stalled" lifter (kilograms, week 7, Lower A today): the reply
// names what changes in words the AI can pass on, so it never has to guess.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import {
  ProposeProgramChangeOutput,
  ProposeSessionAdjustmentOutput,
  ValidateProgramOutput,
} from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedStalled } from "../scripts/seeds/stalled.ts";
import { okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpOverHttp } from "./mcpClient.ts";
import { PROGRAM_SPEC } from "./programSpec.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const lifter = { id: seededAthleteId(1), name: "Sam" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedStalled(database.deps, lifter);
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const ai = () => mcpOverHttp(served.url, devToken(lifter.id));

describe("off days say what goes on the bar", () => {
  it("\"I'm wrecked, make today lighter\" names each lift's new load in kg", async () => {
    const sent = okOf(
      await ai().call("propose_session_adjustment", {
        date: "2026-12-15",
        changes: [
          { op: "scale_load", pct: -10 },
          { op: "change_sets", delta: -1 },
        ],
        ...write("Wrecked today, lighter session"),
      }),
      ProposeSessionAdjustmentOutput,
    );
    expect(sent.proposal.title).toBe("Lower A on Tue 15 Dec: 2 changes");
    expect(sent.diff.items.map((item) => [item.where, item.from, item.to])).toEqual([
      ["Lower A · Back Squat", "127.5 kg", "115 kg"],
      ["Lower A · Seated Leg Curl", "52.5 kg", "47.5 kg"],
      ["Lower A · all 2 exercises", "6 sets", "4 sets"],
    ]);
  });

  it("a lighter day alone is titled by how much lighter", async () => {
    const sent = okOf(
      await ai().call("propose_session_adjustment", {
        date: "2026-12-15",
        changes: [{ op: "scale_load", pct: -10 }],
        ...write("Slept badly, a little lighter"),
      }),
      ProposeSessionAdjustmentOutput,
    );
    expect(sent.proposal.title).toBe("Lower A on Tue 15 Dec: lighter weights");
  });
});

describe("program changes show what changed", () => {
  it('"Sessions must fit in 45 minutes" shows the shorter rest in the diff', async () => {
    const program = okOf(await ai().call("get_program"), GetProgramOutput);
    const sent = okOf(
      await ai().call("propose_program_change", {
        program_id: program.program.id,
        base_version: program.program.version,
        title: "Shorter rests",
        changes: [{ op: "update_prescription", slot_key: "lower-b.2", set: { rest_s: 90 } }],
        ...write("Shorter rests so each session fits in 45 minutes"),
      }),
      ProposeProgramChangeOutput,
    );
    const [item] = sent.diff.items;
    expect(item?.from).toMatch(/ · default rest$/);
    expect(item?.to).toMatch(/ · rest 1:30$/);
  });
});

describe("validate_program reads cleanly", () => {
  it("days of one length read as one time, not a range", async () => {
    const checked = okOf(await ai().call("validate_program", { program: PROGRAM_SPEC }), ValidateProgramOutput);
    expect(checked.headline).toMatch(/^Valid\. 1 day, 6 sets a week, \d+ min a day\.$/);
  });
});
