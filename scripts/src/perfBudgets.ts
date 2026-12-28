// perf-budgets.json (RFC 0008, parts 5 and 6). Every budget names the test
// that measures it, and a budget only rises when its reason changes with it.
// iPhone budgets need a test once the UI test target exists.
import { isRecord } from "./ratchets.ts";
import type { Problem } from "./problem.ts";

export const BUDGETS_FILE = "perf-budgets.json";
const IOS_TESTS = "apps/ios/TopsetUITests/";

export interface Budget {
  readonly id: string;
  readonly limit: number;
  readonly platform: string;
  readonly reason: string;
  readonly test?: string;
}

function toBudget(row: unknown): Budget {
  if (!isRecord(row)) {
    throw new Error(`${BUDGETS_FILE}: every budget is an object.`);
  }
  const { id, limit, platform, reason, test } = row;
  if (typeof id !== "string" || typeof limit !== "number" || typeof platform !== "string") {
    throw new TypeError(`${BUDGETS_FILE}: every budget has a string id, a number limit and a platform.`);
  }
  if (typeof reason !== "string" || reason.length === 0) {
    throw new Error(`${BUDGETS_FILE}: ${id} needs a reason.`);
  }
  const base = { id, limit, platform, reason };
  return typeof test === "string" ? { ...base, test } : base;
}

export function parseBudgets(text: string): Budget[] {
  const value: unknown = JSON.parse(text);
  const rows = isRecord(value) ? value.budgets : undefined;
  if (!Array.isArray(rows)) {
    throw new TypeError(`${BUDGETS_FILE} must be {"budgets": [...]}.`);
  }
  return rows.map((row: unknown) => toBudget(row));
}

function testProblem(budget: Budget, files: ReadonlySet<string>, read: (file: string) => string): string | null {
  if (budget.test === undefined) {
    const iosTestsExist = [...files].some((file) => file.startsWith(IOS_TESTS));
    if (budget.platform === "ios" && !iosTestsExist) {
      return null;
    }
    return `${budget.id} names no test. Add "test": the file that measures it and fails over the limit.`;
  }
  if (!files.has(budget.test)) {
    return `${budget.id}: ${budget.test} does not exist.`;
  }
  if (!read(budget.test).includes(`"${budget.id}"`)) {
    return `${budget.id}: ${budget.test} never reads this budget. Look it up by id ("${budget.id}").`;
  }
  return null;
}

/** Every budget is measured: its test exists and looks it up by id. */
export function checkBudgetTests(budgets: readonly Budget[], files: readonly string[], read: (file: string) => string) {
  const all = new Set(files);
  return budgets.flatMap((budget): Problem[] => {
    const message = testProblem(budget, all, read);
    return message === null ? [] : [{ file: BUDGETS_FILE, message: `${message} (RFC 0008)` }];
  });
}

/** Ids in the file's "retired" list: budgets removed on purpose, each with a reason. */
export function parseRetired(text: string): string[] {
  const value: unknown = JSON.parse(text);
  const rows = isRecord(value) ? value.retired : undefined;
  if (rows === undefined) {
    return [];
  }
  if (!Array.isArray(rows)) {
    throw new TypeError(`${BUDGETS_FILE}: "retired" is a list of {id, reason}.`);
  }
  return rows.map((row: unknown) => {
    const ok = isRecord(row) && typeof row.id === "string" && typeof row.reason === "string";
    if (!ok || row.reason === "") {
      throw new Error(`${BUDGETS_FILE}: each retired budget has an id and a reason.`);
    }
    return String(row.id);
  });
}

/** Against main's file: a budget that rose must carry a new reason, and one that left must be retired with a reason. */
export function checkBudgetsTighten(
  base: readonly Budget[],
  current: readonly Budget[],
  retired: readonly string[] = [],
) {
  const gone = base
    .filter((old) => !current.some((budget) => budget.id === old.id) && !retired.includes(old.id))
    .map((old) => ({
      file: BUDGETS_FILE,
      message:
        `${old.id} was removed. A budget only leaves when its path does: add {"id": "${old.id}", "reason": ...} ` +
        `to "retired", or put it back. (RFC 0008)`,
    }));
  return [...gone, ...raised(base, current)];
}

function raised(base: readonly Budget[], current: readonly Budget[]): Problem[] {
  return current.flatMap((budget) => {
    const before = base.find((old) => old.id === budget.id);
    if (before === undefined || budget.limit <= before.limit || budget.reason !== before.reason) {
      return [];
    }
    const message =
      `${budget.id} rose from ${before.limit} to ${budget.limit} with the same reason. Budgets only tighten: ` +
      `fix the code, or rewrite the reason to say why the path now needs more. (RFC 0008)`;
    return [{ file: BUDGETS_FILE, message }];
  });
}

/** The Swift file whose `Budget` limits the app holds real taps to, and the budget each one repeats. */
export const FIELD_BUDGETS_FILE = "apps/ios/Packages/TopsetKit/Sources/Store/Stopwatch.swift";
const FIELD_BUDGETS: Readonly<Record<string, string>> = {
  logSet: "log_set",
  openWorkout: "resume_workout",
  hang: "hangs",
  launch: "home_ready",
  answer: "server_answer",
};

/** The limits the app warns at on a lifter's phone are the ones the tests hold it to. */
export function checkFieldBudgets(budgets: readonly Budget[], swift: string): Problem[] {
  const found = new Map(
    [...swift.matchAll(/static let (\w+) = ([\d.]+)/g)].map(([, name = "", ms]) => [name, Number(ms)]),
  );
  const names = new Set([...found.keys(), ...Object.keys(FIELD_BUDGETS)]);
  return [...names].flatMap((name) => {
    const id = FIELD_BUDGETS[name];
    const limit = budgets.find((budget) => budget.id === id)?.limit;
    if (limit !== undefined && found.get(name) === limit) {
      return [];
    }
    const message =
      id === undefined
        ? `Budget.${name} has no budget in ${BUDGETS_FILE}. Name the one it repeats in FIELD_BUDGETS.`
        : `Budget.${name} is ${found.get(name) ?? "missing"} but "${id}" in ${BUDGETS_FILE} is ${limit ?? "missing"}. Make them match.`;
    return [{ file: FIELD_BUDGETS_FILE, message }];
  });
}
