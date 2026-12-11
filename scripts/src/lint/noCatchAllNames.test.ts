import { test } from "vitest";
import { noCatchAllNames } from "./noCatchAllNames.ts";
import { ruleTester } from "./ruleTester.ts";

const code = "export const value = 1;";
const message = (segment: string) =>
  `"${segment}" says nothing about what the code does. Name the file after what it exports and put it in the layer that uses it.`;

test("no-catch-all-names accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("no-catch-all-names", noCatchAllNames, {
    valid: [
      { code, filename: "packages/training/src/loads.ts" },
      { code, filename: "scripts/src/sharedFixtures.ts" },
      { code, filename: "apps/api/src/services/rows.ts" },
    ],
    invalid: [
      { code, filename: "apps/api/src/utils.ts", errors: [{ message: message("utils") }] },
      { code, filename: "packages/schema/src/helpers/dates.ts", errors: [{ message: message("helpers") }] },
      { code, filename: "scripts/src/shared/paths.ts", errors: [{ message: message("shared") }] },
      { code, filename: "apps/api/test/common.ts", errors: [{ message: message("common") }] },
    ],
  });
});
