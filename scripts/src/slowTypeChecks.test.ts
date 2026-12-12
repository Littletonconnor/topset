import { describe, expect, test } from "vitest";
import { slowTypeChecks } from "./slowTypeChecks.ts";

const ROOT = "/repo/apps/ios/Packages/TopsetKit/";
const LOG = [
  "CompileSwift normal arm64 /repo/apps/ios/Packages/TopsetKit/Sources/Home/HomeScreen.swift",
  `412.30ms\t${ROOT}Sources/Home/HomeScreen.swift:42:17\tgetter body`,
  `0.04ms\t${ROOT}Sources/Store/Workout.swift:10:5\tinitializer init()`,
  `90.10ms\t${ROOT}Sources/Logging/SetRow.swift:88:22`,
  `120.00ms\t${ROOT}Sources/Logging/SetRow.swift:88:22`,
].join("\n");

describe("slowTypeChecks", () => {
  test("names the slowest places first, each once, relative to the package", () => {
    expect(slowTypeChecks(LOG, { atLeastMs: 50, root: ROOT, limit: 10 })).toEqual([
      { ms: 412.3, where: "Sources/Home/HomeScreen.swift:42:17", what: "getter body" },
      { ms: 120, where: "Sources/Logging/SetRow.swift:88:22", what: "expression" },
    ]);
  });

  test("keeps to the limit", () => {
    expect(slowTypeChecks(LOG, { atLeastMs: 0, root: ROOT, limit: 1 })).toHaveLength(1);
  });
});
