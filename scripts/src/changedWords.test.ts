import { describe, expect, it } from "vitest";
import { checkChangedWords } from "./changedWords.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const NOUN = `${KIT}Sources/History/SessionNoun.swift`;
const TEST = `${KIT}Tests/HistoryTests/CardioRecordTests.swift`;
const GALLERY = `${KIT}Sources/DesignSystem/ComponentGallery+Pictures.swift`;
const PICTURE = `${KIT}Tests/DesignSystemTests/Baselines/scene-cards-light.png`;

const check = (
  now: Readonly<Record<string, string>>,
  main: Readonly<Record<string, string>>,
  alsoChanged: readonly string[] = [],
): string[] =>
  checkChangedWords(Object.keys(now), (file) => now[file] ?? "", {
    changed: [...Object.keys(main), ...alsoChanged],
    before: (file) => main[file] ?? "",
  }).map(({ file, message }) => `${file.slice(KIT.length)}: ${message}`);

describe("checkChangedWords", () => {
  it("names a test that still expects words the app stopped saying", () => {
    expect(
      check(
        { [NOUN]: 'let title = "Fastest workout"', [TEST]: '#expect(title == "Fastest session")' },
        { [NOUN]: 'let title = "Fastest session"' },
      ),
    ).toEqual([
      'Tests/HistoryTests/CardioRecordTests.swift: Expects "Fastest session", which this change takes out of the app. Give the test the new words.',
    ]);
  });

  it("accepts words another part of the app still says, and a test's own words", () => {
    const test = '#expect(titles == ["Fastest session", "Made up here"])';
    const kept = { [`${KIT}Sources/History/Other.swift`]: 'Text("Fastest session")' };
    expect(check({ ...kept, [NOUN]: "", [TEST]: test }, { [NOUN]: '"Fastest session"' })).toEqual([]);
    const own = '#expect(row(result: "Top set").detail == "Top set")';
    expect(check({ [NOUN]: "", [TEST]: own }, { [NOUN]: '"Top set"' })).toEqual([]);
  });

  it("reads neither comments nor ids", () => {
    const main = { [NOUN]: '// "Fastest session"\nlet id = "back-squat"' };
    expect(check({ [NOUN]: "", [TEST]: '"Fastest session" "back-squat"' }, main)).toEqual([]);
  });

  it("asks for a component's picture again when its words change", () => {
    const now = { [GALLERY]: 'Text("Add reps, then weight")' };
    const main = { [GALLERY]: 'Text("Double progression")' };
    expect(check(now, main)).toEqual([
      `Sources/DesignSystem/ComponentGallery+Pictures.swift: No longer draws "Double progression", so its reviewed picture is out of date. Delete that component's images in ${KIT}Tests/DesignSystemTests/Baselines/; macOS CI prints the new ones to commit.`,
    ]);
    expect(check(now, main, [PICTURE])).toEqual([]);
  });
});
