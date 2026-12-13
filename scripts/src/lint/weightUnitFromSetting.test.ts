import { test } from "vitest";
import { ruleTester } from "./ruleTester.ts";
import { weightUnitFromSetting } from "./weightUnitFromSetting.ts";

const message = (found: string) =>
  `"${found}" hard-codes a weight unit. Format loads with formatLb or loadText, which read the lifter's unit.`;

test("weight-unit-from-setting accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("weight-unit-from-setting", weightUnitFromSetting, {
    valid: [
      { code: 'export const units = ["lb", "kg"];', filename: "packages/schema/src/primitives.ts" },
      {
        code: "export const line = (n: number, unit: string) => `${n} ${unit}`;",
        filename: "apps/api/src/services/display.ts",
      },
      { code: 'export const note = "Every _lb field stays pounds.";', filename: "packages/schema/src/notes.ts" },
      { code: 'export const load = "100 kg";', filename: "apps/api/test/voice.test.ts" },
      { code: 'export const tip = "5 lb or 2.5 kg on a barbell";', filename: "apps/api/src/mcp/glossary.ts" },
    ],
    invalid: [
      {
        code: 'export const load = "100 kg";',
        filename: "apps/api/src/http/app.ts",
        errors: [{ message: message("0 kg") }],
      },
      {
        code: "export const line = (n: number) => `${n} lb a week`;",
        filename: "packages/training/src/trend.ts",
        errors: [{ message: message("lb") }],
      },
    ],
  });
});
