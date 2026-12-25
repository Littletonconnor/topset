// Whether main has gained changes to the app that TestFlight does not have yet,
// and which commit to upload. The newest commit whose iPhone tests passed is
// used; when tests alone have held a change up for four hours, main's newest
// commit goes anyway and the build's note says so. While more app changes are on
// their way, uploads start at least two hours apart, because Macs are scarce and
// merges close together can share one. A tested commit that has them all goes at
// once: nothing may look again for hours, since GitHub starts schedules late.

import { isRecord } from "./ratchets.ts";

/** What the app is built from. Tests, docs, the API and the scripts never change it. */
export const APP_PATHS = [
  "apps/ios/Topset/",
  "apps/ios/TopsetShare/",
  "apps/ios/TopsetWatch/",
  "apps/ios/TopsetWatchFace/",
  "apps/ios/TopsetWidgets/",
  "apps/ios/Topset.xcodeproj/project.pbxproj",
  "apps/ios/Packages/TopsetKit/Sources/",
  "apps/ios/Packages/TopsetKit/Package.swift",
  ":(exclude)*.md",
];

const HOUR_MS = 60 * 60 * 1000;
const APART_MS = 2 * HOUR_MS;
const UNTESTED_AFTER_MS = 4 * HOUR_MS;
const MOST_NAMED = 20;

/** An upload of main that was asked for, by hand or by this. */
export interface Upload {
  readonly commit: string;
  readonly startedAt: Date;
  readonly state: "running" | "uploaded" | "failed";
}

/** A change to the app on main. */
export interface AppChange {
  readonly title: string;
  readonly mergedAt: Date;
}

export interface Main {
  readonly now: Date;
  /** Uploads of main, newest first. */
  readonly uploads: readonly Upload[];
  readonly newest: string;
  /** The newest commit whose iPhone tests passed, or null when none is known. */
  readonly tested: string | null;
  /** The app changes in `to` that `from` lacks, newest first: none when `from` is as new. */
  readonly changesBetween: (from: string, to: string) => readonly AppChange[];
}

export type Decision =
  | { readonly kind: "wait"; readonly because: string }
  | { readonly kind: "upload"; readonly commit: string; readonly notes: string };

function notesFor(changes: readonly AppChange[], isTested: boolean): string {
  const named = changes.slice(0, MOST_NAMED).map((change) => `- ${change.title}`);
  const more = changes.length - named.length;
  return [
    "New since the last build:",
    ...named,
    ...(more > 0 ? [`- and ${more} more`] : []),
    ...(isTested ? [] : ["", "The iPhone tests had not passed on this build when it was uploaded."]),
  ].join("\n");
}

/**
 * A commit is tried once: a dropped upload is retried by ios-retry.yml, and one
 * that failed to build fails again until main changes.
 */
function isTried(main: Main, commit: string): boolean {
  return main.uploads.some((upload) => upload.commit === commit);
}

function isTooSoon(main: Main, latest: Upload): boolean {
  return main.now.getTime() - latest.startedAt.getTime() < APART_MS;
}

/** The newest tested commit, when it has app changes the last upload lacks. */
function testedUpload(main: Main, latest: Upload, last: Upload): Decision | null {
  if (main.tested === null || isTried(main, main.tested)) {
    return null;
  }
  const changes = main.changesBetween(last.commit, main.tested);
  if (changes.length === 0) {
    return null;
  }
  const hasMoreComing = main.changesBetween(main.tested, main.newest).length > 0;
  return hasMoreComing && isTooSoon(main, latest)
    ? null
    : { kind: "upload", commit: main.tested, notes: notesFor(changes, true) };
}

/** Main's newest commit, once its oldest app change has waited long enough for the tests. */
function untestedUpload(main: Main, latest: Upload, last: Upload): Decision {
  const waiting = main.changesBetween(last.commit, main.newest);
  const oldest = waiting.at(-1);
  if (oldest === undefined) {
    return { kind: "wait", because: "nothing in the app changed since the last upload" };
  }
  if (isTooSoon(main, latest)) {
    return { kind: "wait", because: "the last upload started under two hours ago and more changes are coming" };
  }
  if (isTried(main, main.newest)) {
    return { kind: "wait", because: "main's newest commit was already tried" };
  }
  if (main.now.getTime() - oldest.mergedAt.getTime() < UNTESTED_AFTER_MS) {
    return { kind: "wait", because: "the iPhone tests have not passed on the new changes yet" };
  }
  return { kind: "upload", commit: main.newest, notes: notesFor(waiting, false) };
}

export function decideUpload(main: Main): Decision {
  const [latest] = main.uploads;
  const last = main.uploads.find((upload) => upload.state === "uploaded");
  if (latest === undefined || last === undefined) {
    return { kind: "wait", because: "no earlier upload of main to compare with; start one by hand" };
  }
  if (latest.state === "running") {
    return { kind: "wait", because: "an upload is still running" };
  }
  return testedUpload(main, latest, last) ?? untestedUpload(main, latest, last);
}
/** Reads `git log --format=%cI%x1f%s%x1f%b%x1e`. A merge commit is named by its pull request's title. */
export function parseChanges(log: string): AppChange[] {
  return log
    .split("\u001E")
    .map((entry) => entry.trim())
    .filter((entry) => entry !== "")
    .map((entry) => {
      const [date = "", subject = "", body = ""] = entry.split("\u001F");
      const pullRequest = subject.startsWith("Merge pull request ") ? body.trim().split("\n")[0] : undefined;
      const title = pullRequest === undefined || pullRequest === "" ? subject : pullRequest;
      return { title: title.replace(/ \(#\d+\)$/, ""), mergedAt: new Date(date) };
    });
}

/** A TestFlight run as GitHub's API lists it. */
export interface WorkflowRun {
  readonly display_title: string;
  readonly head_sha: string;
  readonly created_at: string;
  readonly status: string;
  readonly conclusion: string | null;
}

/** The runs in the API's answer, newest first. An answer that isn't one throws. */
export function parseRuns(json: string): WorkflowRun[] {
  const answer: unknown = JSON.parse(json);
  if (!isRecord(answer) || !Array.isArray(answer.workflow_runs)) {
    throw new TypeError("GitHub's answer lists no workflow runs.");
  }
  return answer.workflow_runs.filter(isRecord).map((run) => ({
    display_title: String(run.display_title),
    head_sha: String(run.head_sha),
    created_at: String(run.created_at),
    status: String(run.status),
    conclusion: typeof run.conclusion === "string" ? run.conclusion : null,
  }));
}

/** The run's title names the commit it built; one from before titles did built its own. */
export function toUpload(run: WorkflowRun): Upload {
  const commit = /\b[0-9a-f]{40}\b/.exec(run.display_title)?.[0] ?? run.head_sha;
  const finished = run.conclusion === "success" ? "uploaded" : "failed";
  return {
    commit,
    startedAt: new Date(run.created_at),
    state: run.status === "completed" ? finished : "running",
  };
}
