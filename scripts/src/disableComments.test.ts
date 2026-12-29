import { expect, test } from "vitest";
import { checkDisableComments } from "./disableComments.ts";

// Built from parts so this file does not trip the check it tests.
const directive = (head: string, tail: string) => head + tail;

const withDirective = () => `// ${directive("oxlint", "-disable")} no-console`;

test("accepts source without directives, and ignores files that are not source", () => {
  expect(checkDisableComments(["packages/a/src/a.ts"], () => "const a = 1;")).toEqual([]);
  expect(checkDisableComments(["rfc/0004-lint.md"], withDirective)).toEqual([]);
});

test("rejects lint and type-check directives in TypeScript and Swift", () => {
  const sources: Record<string, string> = {
    "a.ts": `// ${directive("eslint", "-disable-next-line")}`,
    "b.ts": `// ${directive("@ts", "-expect-error")}`,
    "b.tsx": `// ${directive("oxlint", "-disable-line")}`,
    "c.css": `/* ${directive("stylelint", "-disable")} */`,
    "C.swift": `// ${directive("swiftlint", ":disable")} force_unwrapping`,
  };
  const problems = checkDisableComments(Object.keys(sources), (file) => sources[file] ?? "");
  expect(problems.map((problem) => problem.file)).toEqual(["a.ts", "b.ts", "b.tsx", "c.css", "C.swift"]);
});
