// Moves pull requests onto main, from land.yml: `node scripts/land.ts pick`
// merges the ready ones on the `landing` branch, and `node scripts/land.ts
// settle` moves main there once every check passed, or sends back the one at
// fault. Needs the whole history, GH_TOKEN, REPO (owner/name) and RUN_ID.
import { spawnSync } from "node:child_process";
import { appendFileSync } from "node:fs";
import type { Pull } from "./src/land.ts";
import {
  GATE_STATUS,
  LAND_LABEL,
  MAC_PATHS,
  decideOutcome,
  gateState,
  gitPaths,
  groupSize,
  hasOwnChecks,
  parsePulls,
  wasMacMissing,
} from "./src/land.ts";

function need(name: string): string {
  const value = process.env[name];
  if (value === undefined || value === "") {
    throw new Error(`land: set ${name}`);
  }
  return value;
}

const repo = need("REPO");
const runId = need("RUN_ID");
const runUrl = `https://github.com/${repo}/actions/runs/${runId}`;

function attempt(command: string, args: readonly string[]) {
  return spawnSync(command, args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
}

function run(command: string, args: readonly string[]): string {
  const result = attempt(command, args);
  if (result.status !== 0) {
    throw new Error(`${command} ${args.slice(0, 2).join(" ")} failed: ${result.stderr}`);
  }
  return result.stdout.trim();
}

const git = (...args: string[]) => run("git", args);
const api = (path: string, ...args: string[]) => run("gh", ["api", `repos/${repo}/${path}`, ...args]);
const say = (text: string) => process.stdout.write(`${text}\n`);

/** Takes the label off and says why. The comment is what the pull request's author sees. */
function sendBack(number: number, why: string): void {
  api(`issues/${number}/labels/${LAND_LABEL}`, "-X", "DELETE");
  api(`issues/${number}/comments`, "-f", `body=${why} Add the \`${LAND_LABEL}\` label again once it is fixed.`);
  say(`#${number} sent back: ${why}`);
}

/** How many pull requests the last try held, when it failed and main has not moved since. */
function failedLast(): number {
  if (attempt("git", ["rev-parse", "--verify", "--quiet", "origin/landing"]).status !== 0) {
    return 0;
  }
  const isFailed = gateState(api(`commits/${git("rev-parse", "origin/landing")}/statuses`)) === "failure";
  return isFailed ? Number(git("rev-list", "--first-parent", "--count", "origin/main..origin/landing")) : 0;
}

/** Merges the pull request onto what is checked out, or says it could not. */
function merge(pull: Pull): boolean {
  if (attempt("git", ["merge", "--no-ff", "-m", `${pull.title} (#${pull.number})`, pull.head]).status === 0) {
    return true;
  }
  git("reset", "--quiet", "--hard");
  if (attempt("git", ["merge-tree", "--write-tree", "origin/main", pull.head]).status !== 0) {
    sendBack(pull.number, "This conflicts with main. Merge main in and resolve it.");
  }
  return false;
}

function gather(ready: readonly Pull[], most: number): Pull[] {
  git("checkout", "--quiet", "--detach", "origin/main");
  const picked: Pull[] = [];
  for (const pull of ready) {
    if (picked.length < most && merge(pull)) {
      picked.push(pull);
    }
  }
  return picked;
}

const pushLanding = () => attempt("git", ["push", "--force", "origin", "HEAD:refs/heads/landing"]);

function pick(): void {
  const ready = parsePulls(api("pulls?state=open&per_page=100"), repo).filter((pull) =>
    hasOwnChecks(api(`commits/${pull.head}/check-runs?per_page=100`)),
  );
  for (const pull of ready) {
    git("fetch", "--quiet", "origin", pull.head);
  }
  let picked = gather(ready, groupSize(failedLast()));
  if (picked.length === 0) {
    say("Nothing is ready to land.");
    return;
  }
  let pushed = pushLanding();
  if (pushed.status !== 0 && picked.length > 1) {
    // GitHub refuses a workflow file no branch holds yet, which two changes to one file make together.
    picked = gather(picked, 1);
    pushed = pushLanding();
  }
  const [first] = picked;
  if (pushed.status !== 0 && first !== undefined && pushed.stderr.includes("workflow")) {
    sendBack(first.number, "Main changed the same workflow file. Merge main in.");
    return;
  }
  if (pushed.status !== 0) {
    throw new Error(`git push landing failed: ${pushed.stderr}`);
  }
  const needsMac = git("diff", "--name-only", "origin/main", "HEAD", "--", ...gitPaths(MAC_PATHS)) !== "";
  const outputs = [
    `sha=${git("rev-parse", "HEAD")}`,
    `base=${git("rev-parse", "origin/main")}`,
    `mac=${needsMac}`,
    `pulls=${picked.map((pull) => pull.number).join(" ")}`,
  ];
  appendFileSync(need("GITHUB_OUTPUT"), `${outputs.join("\n")}\n`);
  say(outputs.join("\n"));
}

function mark(sha: string, state: "success" | "failure", description: string): void {
  const fields = { state, context: GATE_STATUS, description, target_url: runUrl };
  api(`statuses/${sha}`, ...Object.entries(fields).flatMap(([name, value]) => ["-f", `${name}=${value}`]));
}

function settle(): void {
  const sha = need("SHA");
  const pulls = need("PULLS").split(" ").map(Number);
  const isMacMissing = wasMacMissing(api(`actions/runs/${runId}/jobs?per_page=100`));
  const outcome = decideOutcome(need("LINUX"), need("MAC"), isMacMissing);
  say(`${outcome}: ${pulls.map((number) => `#${number}`).join(", ")}`);
  if (outcome === "passed") {
    mark(sha, "success", "Every check passed on this commit");
    // Railway deploys `server`. Neither push is forced, so git refuses both if either branch moved.
    git("push", "--atomic", "origin", `${sha}:refs/heads/main`, `${sha}:refs/heads/server`);
  }
  if (outcome === "failed") {
    mark(sha, "failure", "A check failed on this commit");
    const [only] = pulls;
    if (pulls.length === 1 && only !== undefined) {
      sendBack(only, `This failed on top of main, so main did not take it: ${runUrl}`);
    }
  }
}

const command = process.argv[2];
if (command === "pick") {
  pick();
} else if (command === "settle") {
  settle();
} else {
  process.stderr.write("land: say pick or settle\n");
  process.exitCode = 64;
}
