import { describe, expect, test } from "vitest";
import { checkSwiftFileNames, checkSwiftFiles, checkSwiftLayers, checkTypeScriptImports } from "./layers.ts";

const target = (name: string, dependencies: string[] = [], isTest = false) => ({ name, dependencies, test: isTest });
const KIT = "apps/ios/Packages/TopsetKit";

describe("checkSwiftLayers", () => {
  test("accepts imports that point down", () => {
    const targets = [
      target("Store", ["Contracts", "APIClient"]),
      target("Home", ["Store", "DesignSystem"]),
      target("AppFeature", ["Home", "Store"]),
      target("HomeTests", ["Home", "Store"], true),
    ];
    expect(checkSwiftLayers(targets)).toEqual([]);
  });

  test("rejects an import up a layer, across features, or to the network", () => {
    const targets = [target("Store", ["Home"]), target("Home", ["Programs"]), target("Home", ["APIClient"])];
    expect(checkSwiftLayers(targets).map((problem) => problem.message)).toEqual([
      "Store may not import Home; it may import Contracts, Training, APIClient, HistoryFiles. (RFC 0002)",
      expect.stringContaining("Home may not import Programs"),
      expect.stringContaining("Home may not import APIClient"),
    ]);
  });

  test("rejects a target with no row in the table", () => {
    expect(checkSwiftLayers([target("Utilities")])).toHaveLength(1);
  });
});

describe("checkSwiftFiles", () => {
  const targets = [target("Store"), target("StoreTests", ["Store"], true)];

  test("accepts a test that mirrors a source file", () => {
    const files = [`${KIT}/Sources/Store/TopsetStore.swift`, `${KIT}/Tests/StoreTests/TopsetStoreTests.swift`];
    expect(checkSwiftFiles(files, targets)).toEqual([]);
  });

  test("rejects a test with no source, and a folder with no target", () => {
    const files = [`${KIT}/Tests/StoreTests/GoneTests.swift`, `${KIT}/Sources/Logging/LogScreen.swift`];
    expect(checkSwiftFiles(files, targets)).toHaveLength(2);
  });
});

const check = (file: string, source: string) => checkTypeScriptImports([file], () => source);

describe("checkTypeScriptImports", () => {
  test("accepts imports inside the package and by package name", () => {
    expect(check("packages/schema/src/log.ts", 'import { z } from "zod";\nimport { A } from "./ids.ts";')).toEqual([]);
    expect(check("packages/schema/test/a.test.ts", 'import c from "@topset/catalog/exercises.json";')).toEqual([]);
  });

  test("rejects a relative import into another package, and a package importing an app", () => {
    expect(check("packages/schema/src/log.ts", 'import { e1rm } from "../../training/src/e1rm.ts";')).toHaveLength(1);
    expect(check("packages/schema/src/log.ts", 'export { app } from "@topset/api/src/http/app.ts";')).toHaveLength(1);
    expect(check("apps/marketing/src/parts/a.tsx", 'import { b } from "../../../api/src/b.ts";')).toHaveLength(1);
  });
});

describe("Swift file names", () => {
  const kit = "apps/ios/Packages/TopsetKit/";

  test("two files of one name in a target are refused, even in different folders", () => {
    const problems = checkSwiftFileNames([
      `${kit}Sources/Store/Generated/Gym.swift`,
      `${kit}Sources/Store/Models/Gym.swift`,
      `${kit}Sources/Settings/Gym.swift`,
      `${kit}Tests/StoreTests/Models/GymTests.swift`,
    ]);
    expect(problems.map((problem) => problem.file)).toEqual([`${kit}Sources/Store/Models/Gym.swift`]);
  });
});
