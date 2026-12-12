import { expect, test } from "vitest";
import { RAILWAY_FILE, checkDeployWatch, parseWatchPatterns } from "./deployWatch.ts";

const manifests: Record<string, unknown> = {
  "apps/api/package.json": { name: "@topset/api", dependencies: { "@topset/schema": "workspace:*", zod: "4.6.7" } },
  "packages/schema/package.json": { name: "@topset/schema", dependencies: { "@topset/catalog": "workspace:*" } },
  "packages/catalog/package.json": { name: "@topset/catalog" },
  "packages/tokens/package.json": { name: "@topset/tokens" },
};

function check(railway: string) {
  const files = [...Object.keys(manifests), RAILWAY_FILE];
  return checkDeployWatch(files, (file) => (file === RAILWAY_FILE ? railway : JSON.stringify(manifests[file])));
}

test("reads the watch patterns, negations included", () => {
  expect(parseWatchPatterns('watchPatterns: [\n  "/apps/api/**",\n  "!**/*.md",\n],')).toEqual([
    "/apps/api/**",
    "!**/*.md",
  ]);
});

test("accepts patterns for every package the API reaches, directly or through another", () => {
  expect(check('watchPatterns: ["/apps/api/**", "/packages/schema/**", "/packages/catalog/**"]')).toEqual([]);
});

test("names a package the API reaches only through another one", () => {
  const problems = check('watchPatterns: ["/apps/api/**", "/packages/schema/**"]');
  expect(problems.map((problem) => problem.message)).toEqual([
    'The API imports packages/catalog at run time, so add "/packages/catalog/**" to watchPatterns, or a change there never deploys.',
  ]);
});
