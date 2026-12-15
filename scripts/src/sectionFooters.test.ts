import { expect, test } from "vitest";
import { checkSectionFooters, measure } from "./sectionFooters.ts";

const SCREEN = "apps/ios/Packages/TopsetKit/Sources/Settings/GymScreen.swift";

const check = (contents: Record<string, string>) => {
  const read = (file: string): string => contents[file] ?? "";
  return checkSectionFooters(Object.keys(contents), read);
};

test("accepts a footer that states a consequence", () => {
  expect(
    check({
      [SCREEN]: [
        "Section {",
        '    Toggle("Fill in warm-up sets", isOn: $on)',
        "} footer: {",
        String.raw`    Text("Week \(week) only. Next week goes back to the plan.")`,
        "}",
      ].join("\n"),
    }),
  ).toEqual([]);
});

test("names a footer that explains, with the line its footer starts on", () => {
  const problems = check({
    [SCREEN]: [
      "Section {",
      '    Picker("Bar", selection: $bar) {}',
      "} footer: {",
      "    Text(",
      '        "Plates you own in pairs. Used for plate math. The defaults fit a typical commercial gym."',
      "    )",
      "}",
    ].join("\n"),
  });
  expect(problems.map((problem) => problem.file)).toEqual([`${SCREEN}:3`]);
  expect(problems[0]?.message).toContain("InfoTopic");
});

test("names a footer past 25 words in one sentence", () => {
  const long = Array.from({ length: 26 }, () => "word").join(" ");
  expect(check({ [SCREEN]: `} footer: { Text("${long}.") }` })).toHaveLength(1);
});

test("stops at the footer's closing brace", () => {
  expect(
    check({
      [SCREEN]: [
        "} footer: {",
        '    Text("Saved.")',
        "}",
        'let lede = "One sentence. Two sentences. Three sentences, outside any footer."',
      ].join("\n"),
    }),
  ).toEqual([]);
});

test("skips tests and code outside the app", () => {
  const long = '} footer: { Text("One. Two. Three.") }';
  expect(
    check({
      "apps/ios/Packages/TopsetKit/Tests/SettingsTests/GymTests.swift": long,
      "apps/api/src/footer.ts": long,
    }),
  ).toEqual([]);
});

test("counts an interpolation as one word", () => {
  expect(measure(String.raw`\(preview.summary.sets) sets in all.`)).toEqual({ words: 4, sentences: 1 });
  expect(measure("RPE 8. Two left. 6.5 is not whole.")).toEqual({ words: 8, sentences: 3 });
});
