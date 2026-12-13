import { test } from "vitest";
import { poundsOnly } from "./poundsOnly.ts";
import { ruleTester } from "./ruleTester.ts";

const message = (word: string) =>
  `"${word}" names kilograms, and Topset is pounds only. Write loads as \`185 lb × 5 @ RPE 8\`.`;

test("pounds-only accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("pounds-only", poundsOnly, {
    valid: [
      { code: 'export const unit = "lb";', filename: "apps/api/src/services/notes.ts" },
      { code: "// Never kg.\nexport const unit = 1;", filename: "packages/training/src/voice.ts" },
      { code: 'export const word = "background";', filename: "packages/schema/src/notes.ts" },
      { code: 'export const unit = "kg";', filename: "apps/api/test/voice.test.ts" },
      { code: 'export const unit = "kg";', filename: "scripts/src/lint/poundsOnly.ts" },
      { code: 'export const units = ["lb", "kg"];', filename: "packages/schema/src/primitives.ts" },
    ],
    invalid: [
      {
        code: 'export const load = "100 kg";',
        filename: "apps/api/src/http/app.ts",
        errors: [{ message: message("kg") }],
      },
      {
        code: "export const line = (n: number) => `${n} Kilograms`;",
        filename: "packages/training/src/progression/voice.ts",
        errors: [{ message: message("Kilograms") }],
      },
    ],
  });
});
