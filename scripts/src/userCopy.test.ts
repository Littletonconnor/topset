import { expect, test } from "vitest";
import { checkUserCopy } from "./userCopy.ts";

const SCREEN = "apps/ios/Packages/TopsetKit/Sources/Programs/AskAIScreen.swift";

const check = (contents: Record<string, string>) => {
  const read = (file: string): string => contents[file] ?? "";
  return checkUserCopy(Object.keys(contents), read);
};

test("accepts copy that says what the lifter can do", () => {
  expect(
    check({
      [SCREEN]: [
        'Text("Ask Claude and it drafts a program here to review.")',
        'Text("It can never change a logged set.")',
        'Text("Add on gemini.google.com · US personal accounts")',
      ].join("\n"),
    }),
  ).toEqual([]);
});

test("names copy that says what Topset lacks, with the line", () => {
  const problems = check({
    [SCREEN]: ['Text("Ask Claude")', 'let lead = String(localized: "There\'s no chatbot in this app.")'].join("\n"),
  });
  expect(problems.map((problem) => problem.file)).toEqual([`${SCREEN}:2`]);
  expect(problems[0]?.message).toContain("Says what Topset lacks");
});

test("names 'we', hype, exclamation marks, clicks and 'are you sure'", () => {
  const problems = check({
    [SCREEN]: [
      'Text("We\'ll send you a code.")',
      'Text("Oops, that failed.")',
      'Text("New best!")',
      'Text("Click Save.")',
      'Text("Are you sure?")',
      'Text("Everything works without AI.")',
    ].join("\n"),
  });
  expect(problems.map((problem) => problem.file.split(":")[1])).toEqual(["1", "2", "3", "4", "5", "6"]);
});

test("names time estimates, talk about the screen, hedges and empty reassurance", () => {
  const problems = check({
    [SCREEN]: [
      'Text("About a minute. Once per Claude account.")',
      'Text("Pick your days. Takes about five minutes.")',
      'Text("This screen moves on by itself once you approve.")',
      'Text("Topset remembers your pick.")',
      'Text("Connectors are often easiest to add on a computer.")',
      'Text("Change the time there if you like.")',
      'Text("No password, ever.")',
      'Text("Something went wrong.")',
      'Text("Rest about 2 minutes, then log the set.")',
    ].join("\n"),
  });
  expect(problems.map((problem) => problem.file.split(":")[1])).toEqual(["1", "2", "3", "4", "5", "6", "7", "8"]);
});

test("skips comments, logs, URLs, tests and generated code", () => {
  expect(
    check({
      [SCREEN]: [
        '/// There\'s no chatbot in this app, so "we" never appear.',
        'Diagnostics.note("We synced")',
        'logger.error("Oops")',
        'let dsn = "https://key@o1.ingest.us.sentry.io/1"',
        'let negation = flag != nil ? "a" : "b"',
        String.raw`let line = "\(span) · \(often)"`,
      ].join("\n"),
      "apps/ios/Packages/TopsetKit/Tests/ProgramsTests/AskAIScreenTests.swift": '#expect(text == "We did it!")',
      "apps/ios/Packages/TopsetKit/Sources/APIClient/Generated/Routes.swift": 'case never = "Oops!"',
      "apps/api/src/mcp/instructions.ts": '"We never run a model!"',
    }),
  ).toEqual([]);
});
