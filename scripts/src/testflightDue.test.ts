import { describe, expect, test } from "vitest";
import type { AppChange, Main, Upload } from "./testflightDue.ts";
import { decideUpload, parseChanges, parseRuns, toUpload } from "./testflightDue.ts";

const now = new Date("2026-12-24T20:00:00Z");
const hoursAgo = (hours: number) => new Date(now.getTime() - hours * 60 * 60 * 1000);
const uploaded: Upload = { commit: "old", startedAt: hoursAgo(3), state: "uploaded" };
const change = (title: string, hours: number): AppChange => ({ title, mergedAt: hoursAgo(hours) });

/** Main with one new app change, tested, and the last upload three hours ago. */
function main(changes: Partial<Main> = {}): Main {
  return {
    now,
    uploads: [uploaded],
    newest: "new",
    tested: "new",
    changesBetween: (from, to) => (from === to ? [] : [change("Lift page", 1)]),
    ...changes,
  };
}

/** Main whose tests have passed on nothing new, with its oldest app change merged `hours` ago. */
function untested(hours: number): Main {
  return main({
    tested: "old",
    changesBetween: (from, to) => (from === to ? [] : [change("Second", 1), change("First", hours)]),
  });
}

describe("decideUpload", () => {
  test("uploads the newest tested commit and says what is new", () => {
    expect(decideUpload(main())).toEqual({
      kind: "upload",
      commit: "new",
      notes: "New since the last build:\n- Lift page",
    });
  });

  test("uploads the tested commit, not an untested one after it", () => {
    expect(decideUpload(main({ tested: "middle" }))).toMatchObject({ kind: "upload", commit: "middle" });
  });

  test("waits when nothing in the app changed", () => {
    expect(decideUpload(main({ changesBetween: () => [] })).kind).toBe("wait");
  });

  test("waits two hours after the last upload started, even one that failed, while more is coming", () => {
    const failed: Upload = { commit: "broken", startedAt: hoursAgo(1.9), state: "failed" };
    expect(decideUpload(main({ tested: "middle", uploads: [failed, uploaded] })).kind).toBe("wait");
    const earlier: Upload = { ...failed, startedAt: hoursAgo(2) };
    expect(decideUpload(main({ tested: "middle", uploads: [earlier, uploaded] })).kind).toBe("upload");
  });
});

describe("decideUpload, when it looks again", () => {
  test("uploads a tested commit with every change at once, however recent the last upload", () => {
    const recent: Upload = { ...uploaded, startedAt: hoursAgo(0.5) };
    expect(decideUpload(main({ uploads: [recent] }))).toMatchObject({ kind: "upload", commit: "new" });
  });

  test("keeps an untested commit two hours from the last upload", () => {
    const recent: Upload = { ...uploaded, startedAt: hoursAgo(1) };
    const waited = untested(9);
    expect(decideUpload({ ...waited, uploads: [recent, { ...uploaded, startedAt: hoursAgo(10) }] }).kind).toBe("wait");
  });

  test("waits for an upload that is still running, however old", () => {
    const running: Upload = { commit: "older", startedAt: hoursAgo(5), state: "running" };
    expect(decideUpload(main({ uploads: [running, uploaded] })).kind).toBe("wait");
  });

  test("never tries the same commit twice", () => {
    const failed: Upload = { commit: "new", startedAt: hoursAgo(5), state: "failed" };
    expect(
      decideUpload(main({ uploads: [failed, uploaded], changesBetween: () => [change("Lift page", 9)] })).kind,
    ).toBe("wait");
  });

  test("waits for the tests, then uploads without them after four hours and says so", () => {
    expect(decideUpload(untested(3.9)).kind).toBe("wait");
    const decision = decideUpload(untested(4));
    expect(decision).toMatchObject({ kind: "upload", commit: "new" });
    expect(decision.kind === "upload" && decision.notes).toContain("tests had not passed");
  });

  test("names twenty changes and counts the rest", () => {
    const changes = Array.from({ length: 23 }, (_, index) => change(`Change ${index}`, 1));
    const decision = decideUpload(main({ changesBetween: () => changes }));
    expect(decision.kind === "upload" && decision.notes.split("\n").at(-1)).toBe("- and 3 more");
  });

  test("waits when no upload has ever finished", () => {
    expect(decideUpload(main({ uploads: [] })).kind).toBe("wait");
  });
});

test("parseChanges names a merge by its pull request and drops the number", () => {
  const log = [
    "2026-12-24T10:00:00-08:00\u001FMerge pull request #608 from someone/branch\u001FLock Screen card\n\nMore.\n\u001E",
    "2026-12-24T09:00:00-08:00\u001FRedraw the ball pass (#625)\u001F\u001E",
  ].join("\n");
  expect(parseChanges(log)).toEqual([
    { title: "Lock Screen card", mergedAt: new Date("2026-12-24T18:00:00Z") },
    { title: "Redraw the ball pass", mergedAt: new Date("2026-12-24T17:00:00Z") },
  ]);
});

describe("toUpload", () => {
  const run = {
    display_title: "TestFlight",
    head_sha: "a".repeat(40),
    created_at: "2026-12-24T18:00:00Z",
    status: "completed",
    conclusion: "success",
  };

  test("takes the commit from the title, and the run's own from before titles named one", () => {
    expect(toUpload({ ...run, display_title: `TestFlight ${"b".repeat(40)}` }).commit).toBe("b".repeat(40));
    expect(toUpload(run).commit).toBe("a".repeat(40));
  });

  test("reads the state", () => {
    expect(toUpload(run).state).toBe("uploaded");
    expect(toUpload({ ...run, conclusion: "failure" }).state).toBe("failed");
    expect(toUpload({ ...run, status: "queued", conclusion: null }).state).toBe("running");
  });
});

test("parseRuns reads GitHub's list and refuses anything else", () => {
  const listed = { display_title: "TestFlight", head_sha: "a", created_at: "b", status: "queued", conclusion: null };
  expect(parseRuns(JSON.stringify({ workflow_runs: [{ ...listed, id: 1 }] }))).toEqual([listed]);
  expect(() => parseRuns('{"message":"Not Found"}')).toThrow("no workflow runs");
});
