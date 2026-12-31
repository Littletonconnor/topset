import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { expect, test } from "vitest";
import { checkMacRetry, macJobs } from "./macRetry.ts";

const workflow = `name: Lifters
on:
  pull_request:
jobs:
  gate:
    runs-on: ubuntu-latest
  lifters:
    runs-on: xcode-27
`;

const retry = (workflows: string, jobs: string) => `on:
  workflow_run:
    workflows: [${workflows}]
run: |
  for name in ${jobs}; do
  photos=$(dropped flows)
`;

test("only the jobs on a Mac count", () => {
  expect(macJobs(workflow)).toEqual(["lifters"]);
});

test("a Mac workflow the retry names, with its job, is fine", () => {
  expect(checkMacRetry("lifters.yml", workflow, retry("iOS, Lifters", "month lifters"))).toEqual([]);
  expect(checkMacRetry("a.yml", workflow.replace("lifters:", "flows:"), retry("Lifters", "month"))).toEqual([]);
});

test("a workflow or a job the retry leaves out is named", () => {
  expect(checkMacRetry("lifters.yml", workflow, retry("iOS", "lifters"))).toHaveLength(1);
  expect(checkMacRetry("lifters.yml", workflow, retry("iOS, Lifters", "month"))).toHaveLength(1);
  expect(checkMacRetry("lifters.yml", workflow, retry("iOS", "month"))).toHaveLength(2);
});

test("a workflow with no Mac job needs no retry", () => {
  expect(checkMacRetry("ci.yml", workflow.replace("xcode-27", "ubuntu-latest"), "")).toEqual([]);
});

// apps/ios/scripts/past-timeouts.sh, which asks Apple again as ios-retry.yml asks GitHub.
const SCRIPT = join(import.meta.dirname, "../../apps/ios/scripts/past-timeouts.sh");

/** Plays an upload that ends each try with the next of `endings`, a line it prints and its exit status. */
function play(endings: readonly (readonly [string, number])[]): { status: number | null; tries: number } {
  const folder = mkdtempSync(join(tmpdir(), "topset-upload-"));
  const tries = join(folder, "tries");
  const cases = endings.map(([line, status], index) => `${index + 1}) echo "${line}"; exit ${status};;`);
  const upload = `echo >> ${tries}; case $(($(wc -l < ${tries}))) in ${cases.join(" ")} esac`;
  const { status } = spawnSync("bash", [SCRIPT, "bash", "-c", upload], { env: { ...process.env, PAUSE: "0" } });
  const count = readFileSync(tries, "utf8").length;
  rmSync(folder, { recursive: true });
  return { status, tries: count };
}

const timedOut = ["error: exportArchive The request timed out.", 70] as const;
const lost = ["error: exportArchive The network connection was lost.", 70] as const;

test("an upload goes again when Apple did not answer", () => {
  expect(play([timedOut, lost, ["EXPORT SUCCEEDED", 0]])).toEqual({ status: 0, tries: 3 });
});

test("three tries without an answer end in 75, so nothing is left out of the build for it", () => {
  expect(play([timedOut, timedOut, lost])).toEqual({ status: 75, tries: 3 });
});

test("a real fault ends at once with its own status", () => {
  const noProfile = ["error: exportArchive No profiles for 'app.topset.Topset.watchkitapp' were found", 70] as const;
  expect(play([noProfile])).toEqual({ status: 70, tries: 1 });
});
