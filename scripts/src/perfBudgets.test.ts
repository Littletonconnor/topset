import { expect, test } from "vitest";
import { checkBudgetTests, checkBudgetsTighten, checkFieldBudgets, parseBudgets, parseRetired } from "./perfBudgets.ts";

const api = { id: "mcp_read", limit: 300, platform: "api", reason: "Reads.", test: "apps/api/test/sweep.test.ts" };
const ios = { id: "log_set", limit: 50, platform: "ios", reason: "Logging." };

test("parses the budgets file and refuses a budget without a reason", () => {
  expect(parseBudgets(JSON.stringify({ budgets: [api, ios] }))).toEqual([api, ios]);
  expect(() => parseBudgets(JSON.stringify({ budgets: [{ ...ios, reason: "" }] }))).toThrow("log_set needs a reason");
});

test("an API budget's test must exist and look the budget up by id", () => {
  const read = (file: string) => (file === api.test ? 'budget("mcp_read")' : "");
  expect(checkBudgetTests([api], [api.test], read)).toEqual([]);
  expect(checkBudgetTests([api], [], read)[0]?.message).toContain("does not exist");
  expect(checkBudgetTests([api], [api.test], () => "")[0]?.message).toContain("never reads this budget");
});

test("an iPhone budget may wait for its test until the UI test target exists", () => {
  expect(checkBudgetTests([ios], [], () => "")).toEqual([]);
  const withUiTests = ["apps/ios/TopsetUITests/LaunchTests.swift"];
  expect(checkBudgetTests([ios], withUiTests, () => "")[0]?.message).toContain("log_set names no test");
});

test("a budget may fall freely, and rise only with a new reason", () => {
  expect(checkBudgetsTighten([api], [{ ...api, limit: 250 }])).toEqual([]);
  expect(checkBudgetsTighten([api], [{ ...api, limit: 400 }])[0]?.message).toContain("rose from 300 to 400");
  expect(checkBudgetsTighten([api], [{ ...api, limit: 400, reason: "Reads now join four tables." }])).toEqual([]);
});

test("a budget may leave only through the retired list, with a reason", () => {
  expect(checkBudgetsTighten([api, ios], [ios])[0]?.message).toContain("mcp_read was removed");
  expect(checkBudgetsTighten([api, ios], [ios], ["mcp_read"])).toEqual([]);
  expect(parseRetired(JSON.stringify({ budgets: [], retired: [{ id: "mcp_read", reason: "Reads moved." }] }))).toEqual([
    "mcp_read",
  ]);
  expect(() => parseRetired(JSON.stringify({ retired: [{ id: "mcp_read", reason: "" }] }))).toThrow(
    "has an id and a reason",
  );
});

test("the limits the app warns at match the budgets, and each one has a budget", () => {
  const budgets = [
    ios,
    { ...ios, id: "resume_workout", limit: 150 },
    { ...ios, id: "home_ready", limit: 600 },
    { ...ios, id: "server_answer", limit: 3000 },
    { ...ios, id: "hangs", limit: 250 },
  ];
  const swift = [
    "static let logSet = 50.0",
    "static let openWorkout = 150.0",
    "static let launch = 600.0",
    "static let answer = 3000.0",
    "static let hang = 250.0",
  ].join("\n");
  expect(checkFieldBudgets(budgets, swift)).toEqual([]);
  expect(checkFieldBudgets(budgets, swift.replace("50.0", "60.0"))[0]?.message).toContain("logSet is 60 but");
  expect(checkFieldBudgets(budgets, `${swift}\nstatic let tab = 8.0`)[0]?.message).toContain("tab has no budget");
  expect(checkFieldBudgets(budgets, "")).toHaveLength(5);
});
