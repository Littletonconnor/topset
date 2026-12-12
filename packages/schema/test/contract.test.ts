import { describe, expect, test } from "vitest";
import { z } from "zod";
import { ChangeOp } from "../src/changes.ts";
import { ProgramID, SessionID } from "../src/ids.ts";
import { TOOLS } from "../src/mcp/tools.ts";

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

describe("MCP tools", () => {
  test("there are 23 tools with unique names", () => {
    const names = TOOLS.map((tool) => tool.name);
    expect(names).toHaveLength(23);
    expect(new Set(names).size).toBe(23);
  });

  test("list_feedback is the one tool only the developer sees, and it only reads", () => {
    const developer = TOOLS.filter((tool) => tool.audience === "developer");
    expect(developer.map((tool) => tool.name)).toEqual(["list_feedback"]);
    expect(developer.every((tool) => tool.readOnly)).toBe(true);
  });

  test.each(TOOLS.map((tool) => [tool.name, tool] as const))("%s takes and returns JSON objects", (_name, tool) => {
    expect(z.toJSONSchema(tool.input, { io: "input" }).type).toBe("object");
    expect(z.toJSONSchema(tool.output, { io: "output" }).type).toBe("object");
  });

  test("every write except withdraw_proposal requires a reason and an idempotency key", () => {
    const writes = TOOLS.filter((tool) => !tool.readOnly && tool.name !== "withdraw_proposal");
    for (const tool of writes) {
      const required = z.toJSONSchema(tool.input, { io: "input" }).required ?? [];
      expect(required, tool.name).toEqual(expect.arrayContaining(["reason", "idempotency_key"]));
    }
  });
});
