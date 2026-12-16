// validate_program heads its reply with the fit check the lifter's review
// shows first: days, time, equipment, limits, sets a week, muscles to bring
// up and lifts that start new. It never makes a program invalid.
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { PROGRAM_SPEC as SPEC, UPPER_LOWER_DAYS } from "./programSpec.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const validate = async (spec: object) => {
  const client = mcpAs(database.deps, await connectAi(database.deps, athleteId));
  return okOf(await client.call("validate_program", { program: spec }), program.ValidateProgramOutput);
};

describe("the fit check in validate_program", () => {
  it("reads a sound week as fitting, in the review's order, and counts the lifts never logged", async () => {
    const out = await validate({ ...SPEC, goal: "muscle", days: UPPER_LOWER_DAYS });
    expect(out.fit).toMatchObject({ fits: true, to_fix: 0, headline: "Fits your week" });
    expect(out.fit.rows.map((row) => row.check)).toEqual(["days", "time", "kit", "volume", "new_lifts"]);
    expect(out.fit.rows[0]?.detail).toBe("4 a week: Mon, Tue, Thu, Fri");
    expect(out.fit.rows.at(-1)?.detail).toMatch(/^\d+ start light while Topset finds the weight$/);
  });

  it("names each thing to fix with its fix, and stays valid", async () => {
    const out = await validate({ ...SPEC, days: [{ ...SPEC.days[0], weekday: "wed" }], focus: ["side_delts"] });
    expect(out.valid).toBe(true);
    expect(out.fit.headline).toBe("2 things to fix");
    expect(out.fit.rows[0]).toMatchObject({
      detail: "Day A is on Wednesday, not one of your days.",
      status: "fix",
      fix: "Move Day A to Monday",
    });
    expect(out.fit.rows.find((row) => row.check === "focus")).toEqual({
      check: "focus",
      title: "Side delts",
      detail: "No lift for it yet",
      status: "fix",
      fix: "Add a lift for it",
    });
  });
});
