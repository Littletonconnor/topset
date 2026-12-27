import { describe, expect, it } from "vitest";
import { checkBareCounts, findBareCounts } from "./swiftCounts.ts";

const FILE = "apps/ios/Packages/TopsetKit/Sources/Friends/RecapText.swift";

const find = (text: string, file = FILE): string[] =>
  findBareCounts([file], () => text).map(({ line, noun }) => `${line} ${noun}`);

describe("findBareCounts", () => {
  it("finds a number beside a plural with no singular near it", () => {
    expect(
      find(`enum RecapText {
    static func days(_ days: Int) -> String { "\\(days) days lifted this week" }
    static func left(_ sets: [Int]) -> String { "\\(sets.count(where: { $0 > 5 })) more sets to go" }
}`),
    ).toEqual(["2 days", "3 sets"]);
  });

  it("accepts a number that has its singular, a share of a total, and a comment", () => {
    expect(
      find(`static func days(_ days: Int) -> String {
    days == 1 ? "1 day" : "\\(days) days"
}`),
    ).toEqual([]);
    expect(find(`far == "1" ? "1 mile" : "\\(far) miles"`)).toEqual([]);
    expect(find(`let line = "\\(done) of \\(planned) workouts"`)).toEqual([]);
    expect(find(`// "\\(count) reps"`)).toEqual([]);
    expect(find(`Text("\\(name) sets the pace")`, FILE.replace("RecapText", "ComponentGallery"))).toEqual([]);
  });
});

describe("checkBareCounts", () => {
  const counts = [
    { file: "A.swift", line: 3, noun: "sets" },
    { file: "B.swift", line: 9, noun: "days" },
  ];

  it("accepts as many as the bar allows", () => {
    expect(checkBareCounts(2, counts, [])).toEqual([]);
  });

  it("names the new ones in the files that changed", () => {
    expect(checkBareCounts(1, counts, ["B.swift"]).map(({ file, message }) => `${file} ${message}`)).toEqual([
      expect.stringContaining('B.swift:9 With one, this reads "1 days". Write the singular beside it'),
    ]);
  });
});
