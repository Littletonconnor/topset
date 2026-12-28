// Programs saved before a prescription gained its newest fields. A version is
// never edited, so its days stay stored without them, and every tool that
// reads or changes the plan must read them as the schema's defaults.
import { GetProgramOutput } from "@topset/schema/mcp/readPlan.ts";
import { GetSessionsOutput } from "@topset/schema/mcp/readTraining.ts";
import { GetHomeContextOutput } from "@topset/schema/mcp/writeHome.ts";
import { ProposeProgramChangeOutput } from "@topset/schema/mcp/writeProgram.ts";
import { sql } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { acceptProposal } from "../src/services/decideProposal.ts";
import { userCaller } from "../src/services/caller.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
let database: TestDatabase;

/** Fields prescriptions gained after the first programs were saved. */
const LATER_FIELDS = ["by_set", "by_week", "mini_sets", "pause_s", "drop_pct"];

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const ai = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));

async function active() {
  const found = await getActiveProgram(database.deps, lifter);
  if (found === null) {
    throw new Error("week3 seeds an active program");
  }
  return found;
}

/** Takes the later fields out of every stored slot. */
async function ageStoredPrograms() {
  await database.deps.db.execute(sql`
    update topset.program_versions set days = (
      select jsonb_agg(jsonb_set(day, '{prescriptions}', (
        select jsonb_agg(slot - ${sql.raw(`'{${LATER_FIELDS.join(",")}}'::text[]`)} order by at)
        from jsonb_array_elements(day->'prescriptions') with ordinality as slots(slot, at)
      )) order by n)
      from jsonb_array_elements(days) with ordinality as d(day, n)
    )`);
}

const lines = (read: ReturnType<typeof GetProgramOutput.parse>) =>
  read.days.flatMap((day) => day.slots.map((slot) => [slot.prescription, slot.next?.display]));

describe("a program saved before its slots had each set's own weight", () => {
  it("reads the same to an AI as one saved today", async () => {
    const mcp = await ai();
    const today = okOf(await mcp.call("get_program", {}), GetProgramOutput);
    await ageStoredPrograms();
    const older = okOf(await mcp.call("get_program", { detail: "full" }), GetProgramOutput);
    expect(lines(older)).toEqual(lines(today));
    expect(older.days[0]?.slots[0]?.full).toMatchObject({ by_set: null, by_week: null });
    okOf(await mcp.call("get_home_context", {}), GetHomeContextOutput);
    okOf(await mcp.call("get_sessions", {}), GetSessionsOutput);
  });

  it("takes a change from an AI, which leaves every other slot as it was", async () => {
    await ageStoredPrograms();
    const { program, version } = await active();
    const [first] = version.days.flatMap((day) => day.prescriptions);
    if (first === undefined) {
      throw new Error("week3 seeds a program with slots");
    }
    const sent = okOf(
      await (
        await ai()
      ).call("propose_program_change", {
        program_id: program.id,
        base_version: version.number,
        title: "Longer rest on the first lift",
        changes: [{ op: "update_prescription", slot_key: first.slot_key, set: { rest_s: 200 } }],
        ...write(),
      }),
      ProposeProgramChangeOutput,
    );
    expect(await acceptProposal(database.deps, lifter, { id: sent.proposal.id })).not.toHaveProperty("error");
    const after = await active();
    expect(after.version.number).toBe(version.number + 1);
    const changed = after.version.days.flatMap((day) => day.prescriptions);
    expect(changed[0]).toEqual({ ...first, rest_s: 200 });
    expect(changed.slice(1)).toEqual(version.days.flatMap((day) => day.prescriptions).slice(1));
  });
});
