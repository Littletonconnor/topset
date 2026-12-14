import { test } from "vitest";
import { ruleTester } from "./ruleTester.ts";
import { weightUnitFromSetting } from "./weightUnitFromSetting.ts";

const message = (found: string) =>
  `"${found}" hard-codes a weight unit. Format loads with formatLb or loadText, which read the lifter's unit.`;
const prose = (found: string) =>
  `"${found}" names a weight unit in a sentence. Say "load" or "weight", or read the unit from the lifter's setting with displayUnit.`;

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
      {
        code: 'export const field = z.number().describe("Load in pounds, whatever the lifter reads.");',
        filename: "packages/schema/src/log.ts",
      },
      { code: 'export const unit = "kg";', filename: "apps/api/src/services/lifterUnits.ts" },
      { code: 'export const note = "Logged loads never change.";', filename: "apps/api/src/services/notes.ts" },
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
      {
        code: 'export const tip = "Loads here are in pounds.";',
        filename: "apps/api/src/services/display.ts",
        errors: [{ message: prose("pounds") }],
      },
      {
        code: "export const line = (gym: string) => `Your ${gym} plates are kg plates`;",
        filename: "packages/report-app/src/format.ts",
        errors: [{ message: prose("kg") }],
      },
    ],
  });
});
