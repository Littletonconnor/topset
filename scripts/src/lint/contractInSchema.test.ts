import { test } from "vitest";
import { contractInSchema } from "./contractInSchema.ts";
import { ruleTester } from "./ruleTester.ts";

const message =
  "Object shapes in routes and tools are the API contract. Define this one in packages/schema, so OpenAPI, the MCP tool list and the Swift types include it, and import it from the file that defines it.";
const code = "export const Window = z.object({ from: z.string() });";

test("contract-in-schema accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("contract-in-schema", contractInSchema, {
    valid: [
      { code, filename: "packages/schema/src/primitives.ts" },
      { code: "export const Out = z.record(z.string(), z.unknown());", filename: "apps/api/src/mcp/server.ts" },
      { code, filename: "apps/api/test/sweepCases.ts" },
    ],
    invalid: [
      { code, filename: "apps/api/src/http/sessions.ts", errors: [{ message }] },
      { code, filename: "apps/api/src/mcp/getSessions.ts", errors: [{ message }] },
    ],
  });
});
