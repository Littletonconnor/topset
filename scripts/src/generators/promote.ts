// pnpm promote <path> <Target>: moves a Swift file to the target a second
// user needs it in (code starts in the package that uses it and moves when a
// second one does), with the test that mirrors it.
const KIT = "apps/ios/Packages/TopsetKit/";
const SOURCE = new RegExp(`^${KIT}Sources/([A-Za-z]+)/(.+\\.swift)$`);

export interface Move {
  readonly from: string;
  readonly to: string;
}

export interface Promotion {
  readonly moves: readonly Move[];
  readonly next: readonly string[];
}

/** The test that mirrors a source file: Sources/Home/Card.swift → Tests/HomeTests/CardTests.swift. */
export function mirrorTest(target: string, relative: string): string {
  return `${KIT}Tests/${target}Tests/${relative.replace(/\.swift$/, "Tests.swift")}`;
}

/**
 * Plans moving one source file, and its test when it has one, from its target
 * to `target`. `exists` answers whether a repo path is present.
 */
export function planPromote(path: string, target: string, exists: (path: string) => boolean): Promotion {
  const match = SOURCE.exec(path);
  if (match === null) {
    throw new Error(`Give a Swift file under ${KIT}Sources/, such as ${KIT}Sources/Home/StatRow.swift.`);
  }
  const [, from = "", relative = ""] = match;
  if (from === target) {
    throw new Error(`${path} is already in ${target}.`);
  }
  if (!exists(`${KIT}Sources/${target}`)) {
    throw new Error(`TopsetKit has no ${target} target.`);
  }
  const to = `${KIT}Sources/${target}/${relative}`;
  if (exists(to)) {
    throw new Error(`${to} already exists. Nothing was moved.`);
  }
  const test = mirrorTest(from, relative);
  const moves = [{ from: path, to }];
  if (exists(test)) {
    moves.push({ from: test, to: mirrorTest(target, relative) });
  }
  return {
    moves,
    next: [
      `Make what other targets use public in ${to}.`,
      `Import ${target} where ${from} used it, and check ${target}'s row in scripts/src/layers.ts allows its imports.`,
      "Run pnpm format, then pnpm verify.",
    ],
  };
}
