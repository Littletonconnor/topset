import { describe, expect, test } from "vitest";
import { z } from "zod";
import { ChangeOp } from "../src/changes.ts";
import { NAMED_SCHEMAS } from "../src/contract.ts";
import { ProgramID, SessionID } from "../src/ids.ts";
import { TOOLS } from "../src/mcp/tools.ts";
import { ROUTES } from "../src/routes.ts";

describe("typed ids", () => {
  test("an id parses only as its own type", () => {
    const id = "ses_01JEB2W9K1C4F8T0V3M6Q7Z2HD";
    expect(SessionID.safeParse(id).success).toBe(true);
    expect(ProgramID.safeParse(id).success).toBe(false);
  });

  test("the error names the expected id type", () => {
    const issue = SessionID.safeParse("prg_01JCX8T4Q9M2W7D1B5R6K3N0PZ").error?.issues[0];
    expect(issue?.message).toContain("SessionID");
  });
});

describe("change ops are patches", () => {
  test("update_prescription keeps fields it does not name", () => {
    const op = ChangeOp.parse({ op: "update_prescription", slot_key: "push-a.1", set: { sets: 4 } });
    expect(op).toEqual({ op: "update_prescription", slot_key: "push-a.1", set: { sets: 4 } });
  });
});

/** Defaults on rows that only the phone that made them sends again, so no older app wipes another's. */
const DEFAULTS_THAT_WIPE_NOTHING: ReadonlySet<string> = new Set([
  "Session.paused_s",
  "ProgramUpload.resumes",
  "CustomExerciseSpec.distance_unit",
  "ChallengeSpec.starts_on",
  "ChallengeSpec.ends_on",
  "ChallengeSpec.goal_m",
  "ChallengeSpec.even",
  "ChallengeSpec.head_start",
  "ChallengeSpec.playing_for",
  "ChallengeSpec.target",
  "ChallengeSpec.load_lb",
]);

describe("bodies that replace a stored row", () => {
  test("no field has a default, because an older app leaves the field out and the default wipes what is stored", () => {
    const bodies = ROUTES.flatMap(({ method, body }) => (method === "put" && body !== undefined ? [body] : []));
    const defaults = bodies.flatMap((name) => {
      const schema: z.ZodType | undefined = Object.entries(NAMED_SCHEMAS).find(([id]) => id === name)?.[1];
      const fields = schema instanceof z.ZodObject ? Object.entries(schema.shape) : [];
      return fields.filter(([, field]) => field instanceof z.ZodDefault).map(([field]) => `${name}.${field}`);
    });
    expect(
      defaults.filter((field) => !DEFAULTS_THAT_WIPE_NOTHING.has(field)),
      "Write .optional() here and keep the stored value in the service when the field is missing.",
    ).toEqual([]);
  });
});

describe("MCP tools", () => {
  test("there are 28 tools with unique names", () => {
    const names = TOOLS.map((tool) => tool.name);
    expect(names).toHaveLength(28);
    expect(new Set(names).size).toBe(28);
  });

  test("the tools that work across lifters are only the developer's", () => {
    const developer = TOOLS.filter((tool) => tool.audience === "developer");
    expect(developer.map((tool) => tool.name)).toEqual([
      "list_feedback",
      "list_early_access",
      "list_people",
      "save_people",
      "list_features",
      "set_feature",
      "list_free_access",
      "set_free_access",
    ]);
  });

  test.each(TOOLS.map((tool) => [tool.name, tool] as const))("%s takes and returns JSON objects", (_name, tool) => {
    expect(z.toJSONSchema(tool.input, { io: "input" }).type).toBe("object");
    expect(z.toJSONSchema(tool.output, { io: "output" }).type).toBe("object");
  });

  test("every write to training except withdraw_proposal requires a reason and an idempotency key", () => {
    const writes = TOOLS.filter(({ audience }) => audience === "lifter").filter(
      (tool) => !tool.readOnly && tool.name !== "withdraw_proposal",
    );
    for (const tool of writes) {
      const required = z.toJSONSchema(tool.input, { io: "input" }).required ?? [];
      expect(required, tool.name).toEqual(expect.arrayContaining(["reason", "idempotency_key"]));
    }
  });
});
