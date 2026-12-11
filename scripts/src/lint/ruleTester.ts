// One RuleTester for the rule tests, rooted at the repository so test file names read as real paths.
// Each test file calls ruleTester.run inside a Vitest test; it throws on the first case that fails.
import { RuleTester } from "oxlint/plugins-dev";
import { REPO_ROOT } from "./rule.ts";

export const ruleTester = new RuleTester({
  cwd: REPO_ROOT,
  languageOptions: { sourceType: "module", parserOptions: { lang: "ts" } },
});
