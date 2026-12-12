import { expect, test } from "vitest";
import { checkNoOwnModel } from "./noOwnModel.ts";

const files = (contents: Record<string, string>) => {
  const read = (file: string): string => contents[file] ?? "";
  return checkNoOwnModel(Object.keys(contents), read);
};

test("accepts packages and code that call no model", () => {
  const manifest = { dependencies: { zod: "4.6.7", "@modelcontextprotocol/sdk": "1.0.0" } };
  expect(
    files({
      "apps/api/package.json": JSON.stringify(manifest),
      "apps/api/src/mcp/server.ts": 'const url = "https://mcp.gettopset.app/v1";',
      "apps/ios/Packages/TopsetKit/Sources/Home/HomeScreen.swift": "import SwiftUI\n",
    }),
  ).toEqual([]);
});

test("names a model SDK in any dependency section, including scoped kits", () => {
  const manifest = { dependencies: { openai: "5.0.0" }, devDependencies: { "@ai-sdk/anthropic": "2.0.0" } };
  const problems = files({ "apps/api/package.json": JSON.stringify(manifest) });
  expect(problems.map((problem) => problem.message.split(" calls ")[0])).toEqual(["openai", "@ai-sdk/anthropic"]);
});

test("names a direct call to a model API or Apple's on-device model", () => {
  const problems = files({
    "apps/api/src/services/summary.ts": 'await fetch("https://api.anthropic.com/v1/messages");',
    "apps/ios/Packages/TopsetKit/Sources/Home/Insight.swift": "import SwiftUI\nimport FoundationModels\n",
  });
  expect(problems.map((problem) => problem.file)).toEqual([
    "apps/api/src/services/summary.ts",
    "apps/ios/Packages/TopsetKit/Sources/Home/Insight.swift",
  ]);
});
