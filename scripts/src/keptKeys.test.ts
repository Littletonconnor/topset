import { describe, expect, it } from "vitest";
import { checkKeptKeys } from "./keptKeys.ts";

const LIST = "apps/ios/Packages/TopsetKit/Sources/Store/KeptKeys.swift";
const GOAL = "apps/ios/Packages/TopsetKit/Sources/Store/Goal.swift";

const found = (source: string, file = GOAL): string[] =>
  checkKeptKeys([LIST, file], (name) =>
    name === LIST
      ? 'static let training = ["weight.goal", "checkIn.opened."]'
      : `import Foundation // UserDefaults\n${source}`,
  ).map((problem) => problem.message.slice(0, problem.message.indexOf(" is saved")));

describe("checkKeptKeys", () => {
  it("passes names in the list, and ones that start as a listed start does", () => {
    expect(found('static let key = "weight.goal"')).toEqual([]);
    expect(found(String.raw`static func openedKey(_ id: String) -> String { "checkIn.opened.\(id)" }`)).toEqual([]);
  });

  it.each([
    ['public static let key = "sore.lifts"', "sore.lifts"],
    ['static let changedAtKey: String = "sore.changedAt"', "sore.changedAt"],
    ['@AppStorage("askAI.client") private var client: String?', "askAI.client"],
    ['defaults.set(1, forKey: "seen")', "seen"],
    [String.raw`private var key: String { "import.answers.\(source)" }`, "import.answers."],
    [String.raw`static func key(_ id: String) -> String { "deck-run-\(id)" }`, "deck-run-"],
  ])("names %s", (source, name) => {
    expect(found(source)).toEqual([`"${name}"`]);
  });

  it("leaves files that save nothing, and the widgets, alone", () => {
    expect(checkKeptKeys([LIST, GOAL], () => 'static let key = "workout"')).toEqual([]);
    expect(found('static let key = "x"', "apps/ios/Packages/TopsetKit/Sources/Widgets/A.swift")).toEqual([]);
  });
});
