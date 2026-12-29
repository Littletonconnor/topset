import { describe, expect, test } from "vitest";
import { checkPlacement } from "./placement.ts";

const messages = (files: string[]) => checkPlacement(files).map((problem) => `${problem.file}: ${problem.message}`);

describe("checkPlacement", () => {
  test("accepts files in their homes", () => {
    expect(
      messages([
        "AGENTS.md",
        "packages/training/src/e1rm.ts",
        "packages/training/test/e1rm.test.ts",
        "packages/schema/scripts/gen.ts",
        "scripts/check.ts",
        "scripts/src/placement.ts",
        "scripts/src/placement.test.ts",
        "apps/api/src/services/programs.ts",
        "apps/api/src/services/programs.test.ts",
        "apps/api/src/main.ts",
        "apps/api/scripts/seeds/week3.ts",
        "apps/api/test/isolation.test.ts",
        "apps/api/drizzle.config.ts",
        "apps/ios/Packages/TopsetKit/Sources/Store/TopsetStore.swift",
        "apps/ios/Topset/TopsetApp.swift",
        "scripts/openapi/Package.swift",
        "rfc/0001-agent-first-repo.md",
        ".railway/railway.ts",
      ]),
    ).toEqual([]);
  });

  test("accepts only the tool file in .railway/", () => {
    expect(messages([".railway/staging.ts"])).toHaveLength(1);
  });

  test("rejects new top-level files and folders", () => {
    expect(messages(["notes.md", "docs/plan.md", "apps/web/index.ts", "packages/ui/src/a.ts"])).toHaveLength(4);
  });

  test("rejects catch-all names in any segment", () => {
    expect(messages(["packages/training/src/utils.ts", "packages/schema/src/common/ids.ts"])).toHaveLength(2);
    expect(messages(["apps/ios/Packages/TopsetKit/Sources/Store/Helpers.swift"])).toHaveLength(1);
  });

  test("rejects TypeScript outside src, test and scripts", () => {
    expect(messages(["packages/training/lib/a.ts", "scripts/lib/a.ts", "apps/api/src/routes/a.ts"])).toHaveLength(3);
    expect(messages(["apps/api/vitest.config.ts", "apps/api/db/seed.ts"])).toHaveLength(2);
  });

  test("a test beside its file needs that file", () => {
    expect(messages(["scripts/src/gone.test.ts"])).toEqual([
      "scripts/src/gone.test.ts: A test sits beside the file it tests; scripts/src/gone.ts does not exist. (RFC 0002)",
    ]);
  });

  test("rejects Swift outside the package and the Xcode targets", () => {
    expect(messages(["apps/ios/Shared/Thing.swift", "apps/ios/Packages/TopsetKit/Thing.swift"])).toHaveLength(2);
  });
});

describe("the marketing site", () => {
  test("accepts its pages, sections, parts, tests and Next's config", () => {
    expect(
      messages([
        "apps/marketing/next.config.ts",
        "apps/marketing/src/app/page.tsx",
        "apps/marketing/src/sections/price.tsx",
        "apps/marketing/src/parts/joinList.ts",
        "apps/marketing/test/page.test.ts",
      ]),
    ).toEqual([]);
  });

  test("rejects any other folder", () => {
    const strays = ["apps/marketing/src/hooks/a.tsx", "apps/marketing/src/a.ts", "apps/marketing/a.ts"];
    expect(messages(strays)).toHaveLength(3);
  });
});

describe("custom symbols", () => {
  test("rejects a custom symbol, because interface icons are SF Symbols", () => {
    expect(
      messages(["apps/ios/Packages/TopsetKit/Sources/DesignSystem/Icons.xcassets/trash.symbolset/trash.svg"]),
    ).toEqual([
      "apps/ios/Packages/TopsetKit/Sources/DesignSystem/Icons.xcassets/trash.symbolset/trash.svg: Interface icons are SF Symbols, so a custom symbol has no home. Exercise drawings are image sets. (RFC 0002)",
    ]);
  });
});
