// Starts a TestFlight upload when main has app changes TestFlight lacks:
// `node scripts/testflightDue.ts [--dry-run]`, from testflight-auto.yml. Needs
// main's history, GH_TOKEN and REPO (owner/name). A dry run only says what it
// would do.
import { spawnSync } from "node:child_process";
import { GATE_STATUS, statusOf } from "./src/land.ts";
import type { WorkflowRun } from "./src/testflightDue.ts";
import { APP_PATHS, decideUpload, parseChanges, parseRuns, toUpload } from "./src/testflightDue.ts";

const repo = process.env.REPO;
if (repo === undefined || repo === "") {
  process.stderr.write("testflightDue: set REPO to owner/name\n");
  process.exit(64);
}
const isDryRun = process.argv.includes("--dry-run");

function run(command: string, args: readonly string[]): string {
  const result = spawnSync(command, args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  if (result.status !== 0) {
    throw new Error(`${command} ${args.slice(0, 2).join(" ")} failed: ${result.stderr}`);
  }
  return result.stdout;
}

function runsOf(workflow: string, query: string): WorkflowRun[] {
  const path = `repos/${repo}/actions/workflows/${workflow}/runs?branch=main&${query}`;
  return parseRuns(run("gh", ["api", path]));
}

const newest = run("git", ["rev-parse", "origin/main"]).trim();
// land.yml tests a commit before main takes it. One pushed by hand is tested by ios.yml afterwards.
const isGated = statusOf(run("gh", ["api", `repos/${repo}/commits/${newest}/statuses`]), GATE_STATUS) === "success";

const decision = decideUpload({
  now: new Date(),
  uploads: runsOf("testflight.yml", "event=workflow_dispatch&per_page=50").map(toUpload),
  newest,
  tested: isGated ? newest : (runsOf("ios.yml", "event=push&status=success&per_page=1")[0]?.head_sha ?? null),
  changesBetween: (from, to) =>
    parseChanges(
      run("git", ["log", "--first-parent", "--format=%cI%x1f%s%x1f%b%x1e", `${from}..${to}`, "--", ...APP_PATHS]),
    ),
});

if (decision.kind === "wait") {
  process.stdout.write(`No upload: ${decision.because}.\n`);
} else {
  process.stdout.write(`Uploading ${decision.commit}.\n${decision.notes}\n`);
  if (!isDryRun) {
    const inputs = ["-f", `inputs[commit]=${decision.commit}`, "-f", `inputs[notes]=${decision.notes}`];
    run("gh", [
      "api",
      "-X",
      "POST",
      `repos/${repo}/actions/workflows/testflight.yml/dispatches`,
      "-f",
      "ref=main",
      ...inputs,
    ]);
  }
}
