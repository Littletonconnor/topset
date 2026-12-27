// Numbers that may only move one way (RFC 0003, part 6; RFC 0005, part 6).
// scripts/ratchets.json records each one. A check fails when a number moves
// the wrong way, and records it when it moves the right way, so the file in a
// commit is always the bar the next change must clear.
import type { Problem } from "./problem.ts";

export const RATCHETS_FILE = "scripts/ratchets.json";

export interface Ratchets {
  /** Rules switched off for a path in oxlint.config.ts. Only goes down. */
  readonly lintOverrides: number;
  /** Paths excused from a SwiftLint rule, in .swiftlint.yml files. Only goes down. */
  readonly swiftLintOverrides: number;
  /** Places the app sorts, formats or searches while SwiftUI draws (swiftDrawing.ts). Only goes down. */
  readonly drawingWork: number;
  /** Numbers beside a plural with no singular near them (swiftCounts.ts). Only goes down. */
  readonly bareCounts: number;
  /** Tests Vitest collects in each package. Only goes up. */
  readonly tests: Readonly<Record<string, number>>;
}

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/** Reads scripts/ratchets.json, refusing any shape but the one above. */
export function parseRatchets(text: string): Ratchets {
  const value: unknown = JSON.parse(text);
  if (
    !isRecord(value) ||
    typeof value.lintOverrides !== "number" ||
    typeof value.swiftLintOverrides !== "number" ||
    typeof value.drawingWork !== "number" ||
    typeof value.bareCounts !== "number" ||
    !isRecord(value.tests)
  ) {
    throw new Error(
      `${RATCHETS_FILE} must be {"lintOverrides": number, "swiftLintOverrides": number, "drawingWork": number, "bareCounts": number, "tests": {package: number}}.`,
    );
  }
  const tests = Object.entries(value.tests).flatMap(([pkg, count]) =>
    typeof count === "number" ? [[pkg, count] as const] : [],
  );
  return {
    lintOverrides: value.lintOverrides,
    swiftLintOverrides: value.swiftLintOverrides,
    drawingWork: value.drawingWork,
    bareCounts: value.bareCounts,
    tests: Object.fromEntries(tests),
  };
}

interface Override {
  readonly rules?: Readonly<Record<string, unknown>>;
}

function isOff(setting: unknown): boolean {
  const level: unknown = Array.isArray(setting) ? setting[0] : setting;
  return level === "off" || level === 0;
}

/** Every rule an override switches off, counted once per override. */
export function countLintOverrides(overrides: readonly Override[]): number {
  return overrides.reduce((total, { rules = {} }) => total + Object.values(rules).filter(isOff).length, 0);
}

export function checkLintOverrides(recorded: number, current: number): Problem[] {
  if (current <= recorded) {
    return [];
  }
  const message =
    `${current} rules are switched off in overrides; the bar is ${recorded}. Fix the code instead of adding an override. ` +
    `A real exception lowers another first, or raises lintOverrides in ${RATCHETS_FILE} with the reason in the commit. (RFC 0004)`;
  return [{ file: "oxlint.config.ts", message }];
}

export function checkSwiftLintOverrides(recorded: number, current: number): Problem[] {
  if (current <= recorded) {
    return [];
  }
  const message =
    `${current} paths are excused from SwiftLint rules; the bar is ${recorded}. Fix the code instead of excusing it. ` +
    `A real exception removes another first, or raises swiftLintOverrides in ${RATCHETS_FILE} with the reason in the commit.`;
  return [{ file: ".swiftlint.yml", message }];
}

/**
 * Paths a SwiftLint config excuses: each entry of an `excluded:` list inside
 * `custom_rules`, and each rule a nested config lists under `disabled_rules`.
 */
export function countSwiftLintOverrides(configs: readonly string[]): number {
  return configs.reduce((total, text) => {
    let section = "";
    let list = "";
    let count = 0;
    for (const line of text.split("\n")) {
      const top = /^([a-z_]+):/.exec(line);
      if (top !== null) {
        section = top[1] ?? "";
      }
      const key = /^\s*([a-z_]+):\s*$/.exec(line);
      if (key !== null) {
        list = key[1] ?? "";
        continue;
      }
      const item = /^\s*- /.test(line);
      const excused = (section === "custom_rules" && list === "excluded") || section === "disabled_rules";
      if (item && excused) {
        count += 1;
      }
    }
    return total + count;
  }, 0);
}

/** Packages whose test count fell below the bar. */
export function checkTestCounts(recorded: Ratchets["tests"], current: Ratchets["tests"]): Problem[] {
  return Object.entries(recorded).flatMap(([pkg, bar]) => {
    const now = current[pkg] ?? 0;
    if (now >= bar) {
      return [];
    }
    const message =
      `${pkg} has ${now} tests; the bar is ${bar}. Restore the deleted tests, or lower tests["${pkg}"] ` +
      `in ${RATCHETS_FILE} in the same change and say why in the commit. (RFC 0005)`;
    return [{ file: RATCHETS_FILE, message }];
  });
}

export type Overrides = Omit<Ratchets, "tests">;

/** The ratchets after a passing run: lint overrides at their new low, test counts at their new high. */
export function tightened(recorded: Ratchets, overrides: Overrides, tests: Ratchets["tests"]): Ratchets {
  const packages = new Set([...Object.keys(recorded.tests), ...Object.keys(tests)]);
  const merged = Object.fromEntries(
    [...packages].toSorted().map((pkg) => [pkg, Math.max(recorded.tests[pkg] ?? 0, tests[pkg] ?? 0)]),
  );
  return {
    lintOverrides: Math.min(recorded.lintOverrides, overrides.lintOverrides),
    swiftLintOverrides: Math.min(recorded.swiftLintOverrides, overrides.swiftLintOverrides),
    drawingWork: Math.min(recorded.drawingWork, overrides.drawingWork),
    bareCounts: Math.min(recorded.bareCounts, overrides.bareCounts),
    tests: merged,
  };
}
