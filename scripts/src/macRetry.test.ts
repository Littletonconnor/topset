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
