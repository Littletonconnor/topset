// A new program reaches every muscle group's weekly range: validate_program
// says it isn't valid, and propose_program refuses it, until it does, except
// for groups the lifter asked to keep under and a strength block's.
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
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

const as = async () => mcpAs(database.deps, await connectAi(database.deps, athleteId));

describe("weekly ranges on a new program", () => {
  const thin = { ...SPEC, goal: "muscle" };

  it("is not valid with a group under its range, and says which and by how much", async () => {
    const out = okOf(await (await as()).call("validate_program", { program: thin }), program.ValidateProgramOutput);
    expect(out.valid).toBe(false);
    const under = out.errors.filter((error) => error.code === "volume_under_range");
    expect(under.map((error) => error.message)).toContain(
      "Chest gets 3 hard sets a week; a new program gives it 10 or more (its range is 10\u201320). Add sets for it as topset://methodology says, name it in keep_under_range if the lifter asked for less, or set as_written if the lifter brought the program.",
    );
    // Glutes and core need no direct work, so they are never under.
    expect(under.some((error) => /^(Glutes|Core) /.test(error.message))).toBe(false);
    // The same group isn't also a warning.
    expect(out.warnings.some((warning) => warning.message.startsWith("Chest "))).toBe(false);
  });

  it("is refused by propose_program the same way", async () => {
    const failed = errorOf(await (await as()).call("propose_program", { program: thin, ...write() }), "invalid_input");
    expect(JSON.stringify(failed)).toContain("volume_under_range");
  });

  it("lets through the groups the lifter asked to keep under", async () => {
    const out = okOf(
      await (
        await as()
      ).call("validate_program", {
        program: thin,
        keep_under_range: ["chest", "back", "shoulders", "quads", "hamstrings", "arms", "calves"],
      }),
      program.ValidateProgramOutput,
    );
    expect(out.valid).toBe(true);
  });

  it("passes a full upper/lower week, and leaves a strength block to its main lifts", async () => {
    const mcp = await as();
    const full = { ...SPEC, goal: "muscle", days: UPPER_LOWER_DAYS };
    expect(okOf(await mcp.call("validate_program", { program: full }), program.ValidateProgramOutput).valid).toBe(true);
    expect(okOf(await mcp.call("validate_program", { program: SPEC }), program.ValidateProgramOutput).valid).toBe(true);
  });
});
