import { readFileSync, readdirSync } from "node:fs";
import { describe, expect, test } from "vitest";
import {
  MAC_PATHS,
  decideOutcome,
  gitPaths,
  groupSize,
  hasOwnChecks,
  nextTry,
  parsePulls,
  statusOf,
  wasMacMissing,
} from "./land.ts";

const pull = (number: number, changes: object = {}) => ({
  number,
  title: `Change ${number}`,
  draft: false,
  labels: [{ name: "land" }],
  head: { sha: `sha${number}`, repo: { full_name: "a/b" } },
  ...changes,
});
const run = (id: number, name: string, conclusion: string | null) => ({ id, name, conclusion });
const status = (context: string, state: string) => ({ context, state });
const jobs = (conclusion: string, steps: object[]) =>
  JSON.stringify({ jobs: [{ name: "mac / build-and-test", conclusion, steps }] });
const checks = (...runs: object[]) => JSON.stringify({ check_runs: runs });

test("takes the labelled pull requests of this repository, oldest first", () => {
  const listed = [
    pull(9),
    pull(3),
    pull(4, { draft: true }),
    pull(5, { labels: [{ name: "flows" }] }),
    pull(6, { head: { sha: "x", repo: { full_name: "stranger/b" } } }),
    pull(7, { head: { sha: "x", repo: null } }),
  ];
  expect(parsePulls(JSON.stringify(listed), "a/b").map(({ number }) => number)).toEqual([3, 9]);
});

describe("hasOwnChecks", () => {
  const passed = [run(1, "verify", "success"), run(2, "swift", "success"), run(3, "review", "skipped")];

  test("passes when each check has", () => {
    expect(hasOwnChecks(checks(...passed))).toBe(true);
  });

  test("waits for one that is missing, still going or failed", () => {
    expect(hasOwnChecks(checks(...passed.slice(1)))).toBe(false);
    expect(hasOwnChecks(checks(...passed.slice(1), run(4, "verify", null)))).toBe(false);
    expect(hasOwnChecks(checks(...passed.slice(1), run(4, "verify", "failure")))).toBe(false);
  });

  test("goes by the newest run of a check", () => {
    expect(hasOwnChecks(checks(...passed, run(9, "verify", "failure")))).toBe(false);
  });
});

test("a failed group is halved until one is left, which is tried alone again", () => {
  expect([0, 8, 5, 2, 1].map(groupSize)).toEqual([8, 4, 2, 1, 1]);
});

test("stops after ten tries in a row without an answer", () => {
  expect([0, 8, 9].map(nextTry)).toEqual([1, 9, null]);
});

test("reads the newest status of a name and ignores the others", () => {
  const listed = JSON.stringify([status("x", "failure"), status("main-gate", "success"), status("main-gate", "error")]);
  expect(statusOf(listed, "main-gate")).toBe("success");
  expect(statusOf("[]", "main-gate")).toBeNull();
});

describe("decideOutcome", () => {
  test("passes only when both sides did, or no Mac was needed", () => {
    expect(decideOutcome("success", "success", false)).toBe("passed");
    expect(decideOutcome("success", "skipped", false)).toBe("passed");
  });

  test("fails on either side", () => {
    expect(decideOutcome("failure", "success", false)).toBe("failed");
    expect(decideOutcome("success", "failure", false)).toBe("failed");
    expect(decideOutcome("failure", "cancelled", true)).toBe("failed");
  });

  test("blames nobody when there was no Mac or the run was stopped", () => {
    expect(decideOutcome("success", "failure", true)).toBe("again");
    expect(decideOutcome("success", "cancelled", false)).toBe("again");
    expect(decideOutcome("cancelled", "success", false)).toBe("again");
  });
});

test("a Mac was missing when its job was cancelled before a step ran", () => {
  expect(wasMacMissing(jobs("cancelled", []))).toBe(true);
  expect(wasMacMissing(jobs("cancelled", [{}]))).toBe(false);
  expect(wasMacMissing(jobs("failure", [{}]))).toBe(false);
});

test("a Mac checks what ios.yml says the app is built from", () => {
  const push = readFileSync(new URL("../../.github/workflows/ios.yml", import.meta.url), "utf8")
    .split("  push:")[1]
    ?.split("workflow_dispatch")[0];
  const listed = [...(push ?? "").matchAll(/^ {6}- "(.+)"$/gm)].map(([, path]) => path);
  expect(MAC_PATHS).toEqual(listed);
  expect(gitPaths(["a/**", "!b/*.md"])).toEqual([":(glob)a/**", ":(exclude,glob)b/*.md"]);
});

test("the workflows land.yml calls ask for no more than the read access it gives them", () => {
  for (const name of ["ci", "ios"]) {
    const workflow = readFileSync(new URL(`../../.github/workflows/${name}.yml`, import.meta.url), "utf8");
    expect(workflow).not.toMatch(/^ +[\w-]+: write$/m);
  }
});

test("no workflow starts on pull_request_target, which GitHub refuses in this repository", () => {
  const folder = new URL("../../.github/workflows/", import.meta.url);
  for (const name of readdirSync(folder)) {
    expect(readFileSync(new URL(name, folder), "utf8"), name).not.toMatch(/^ +pull_request_target:/m);
  }
});
