import { expect, it } from "vitest";
import { problemsIn } from "./swiftKit.ts";
import { checkStoredCodables } from "./swiftStored.ts";

const RUN = `public struct RunDetail: Codable, Sendable {
    let metres: Double
    public func encode(to encoder: any Encoder) throws {}
}`;
const check = (property: string): string[] =>
  problemsIn(checkStoredCodables, {
    "Sources/Contracts/RunDetail.swift": RUN,
    "Sources/Contracts/Split.swift": "public struct Split: Codable, Sendable {\n    let seconds: Double\n}",
    "Sources/Store/Workout.swift": `@Model\npublic final class Workout {\n    ${property}\n}`,
  });

it.each(["public var run: RunDetail?", "private(set) var runs: [RunDetail] = []"])(
  "refuses a stored type that encodes itself: %s",
  (property) => {
    expect(check(property)).toEqual([expect.stringContaining("RunDetail writes its own encode(to:)")]);
  },
);

it.each(["public var run: Data?", "public var splits: [Split] = []", "public var run: RunDetail? { read(runData) }"])(
  "accepts %s",
  (property) => {
    expect(check(property)).toEqual([]);
  },
);
