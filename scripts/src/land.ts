// The rules by which pull requests join main (.github/workflows/land.yml). The
// ones that are ready are merged together on the `landing` branch, that exact
// commit goes through every check, and main moves to it only when all passed.
import { isRecord } from "./ratchets.ts";

/** The label that asks for a pull request to join main. */
export const LAND_LABEL = "land";
/** The commit status main's ruleset requires, which only land.yml gives. */
export const GATE_STATUS = "main-gate";
/** The checks a pull request passes on its own before it may use a Mac. */
export const OWN_CHECKS = ["verify", "swift", "review"];
/** The commit status on a pull request's own head once it has failed alone, so a second time sends it back. */
export const ALONE_STATUS = "land-alone";
const MOST_TOGETHER = 8;
/** Tries in a row without an answer before land.yml stops asking for a Mac. Each waits 15 minutes or more. */
const MOST_TRIES = 10;

/** What the iPhone app is built from: ios.yml's own list. Anything else needs no Mac. */
export const MAC_PATHS = [
  "apps/ios/**",
  "packages/schema/**",
  "packages/tokens/**",
  "packages/training/**",
  "packages/catalog/*.json",
  ".xcode-version",
  ".github/workflows/ios.yml",
  "!**/*.md",
  "!apps/ios/Packages/APITypes/**",
];

/** The same list as git reads it. */
export function gitPaths(patterns: readonly string[]): string[] {
  return patterns.map((pattern) =>
    pattern.startsWith("!") ? `:(exclude,glob)${pattern.slice(1)}` : `:(glob)${pattern}`,
  );
}

export interface Pull {
  readonly number: number;
  readonly title: string;
  readonly head: string;
}

function records(json: string, key?: string): Record<string, unknown>[] {
  let list: unknown = JSON.parse(json);
  if (key !== undefined) {
    list = isRecord(list) ? list[key] : undefined;
  }
  if (!Array.isArray(list)) {
    throw new TypeError(`GitHub's answer has no list${key === undefined ? "" : ` of ${key}`}.`);
  }
  return list.filter(isRecord);
}

/** The open pull requests that ask to land, oldest first. Drafts and forks never land. */
export function parsePulls(json: string, repo: string): Pull[] {
  return records(json)
    .flatMap((pull) => {
      const { head, labels, number } = pull;
      const isAsking = Array.isArray(labels) && labels.some((label) => isRecord(label) && label.name === LAND_LABEL);
      if (!isAsking || pull.draft === true || typeof number !== "number" || !isRecord(head) || !isRecord(head.repo)) {
        return [];
      }
      return head.repo.full_name === repo ? [{ number, title: String(pull.title), head: String(head.sha) }] : [];
    })
    .toSorted((a, b) => a.number - b.number);
}

/** True once each of the pull request's own checks has passed; the newest run of a name counts. */
export function hasOwnChecks(json: string): boolean {
  const runs = records(json, "check_runs").toSorted((a, b) => Number(b.id) - Number(a.id));
  return OWN_CHECKS.every((name) => {
    const newest = runs.find((run) => run.name === name);
    return newest?.conclusion === "success" || newest?.conclusion === "skipped";
  });
}

/**
 * How many to test together. After a group fails, half of it is tried, and half
 * again, until one stands alone. That one is tried alone a second time.
 */
export function groupSize(failedLast: number): number {
  return failedLast === 0 ? MOST_TOGETHER : Math.max(1, Math.floor(failedLast / 2));
}

/** The number of the next try after one without an answer, or null when it is time to stop. */
export function nextTry(tries: number): number | null {
  return tries + 1 < MOST_TRIES ? tries + 1 : null;
}

/** The newest state a commit has under a status name, or null. */
export function statusOf(json: string, context: string): string | null {
  const status = records(json).find((entry) => entry.context === context);
  return typeof status?.state === "string" ? status.state : null;
}

export type Outcome = "passed" | "failed" | "again";

/** Whether GitHub had no Mac: it cancels a job that waited too long, before its first step. */
export function wasMacMissing(json: string): boolean {
  return records(json, "jobs").some(
    (job) =>
      String(job.name).endsWith("build-and-test") &&
      job.conclusion === "cancelled" &&
      (!Array.isArray(job.steps) || job.steps.length === 0),
  );
}

/** What the checks said. Without an answer from a Mac nobody is at fault, so the group is tried again. */
export function decideOutcome(linux: string, mac: string, isMacMissing: boolean): Outcome {
  if (linux === "success" && (mac === "success" || mac === "skipped")) {
    return "passed";
  }
  if (linux === "failure" || (mac === "failure" && !isMacMissing)) {
    return "failed";
  }
  return "again";
}
