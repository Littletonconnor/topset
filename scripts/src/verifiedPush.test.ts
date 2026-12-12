import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterEach, expect, test } from "vitest";
import {
  checkHookSetup,
  checkPush,
  parsePushLines,
  readRecord,
  treeOfCommit,
  workingTree,
  writeRecord,
} from "./verifiedPush.ts";

const ZERO = "0".repeat(40);
const SHA = "a".repeat(40);
const dirs: string[] = [];

function git(cwd: string, ...args: string[]): string {
  const result = spawnSync("git", args, { cwd, encoding: "utf8" });
  expect(result.status, result.stderr).toBe(0);
  return result.stdout.trim();
}

function repo(): string {
  const dir = mkdtempSync(join(tmpdir(), "topset-push-"));
  dirs.push(dir);
  git(dir, "init", "--quiet", "--initial-branch=main");
  git(dir, "config", "user.email", "test@example.com");
  git(dir, "config", "user.name", "Test");
  writeFileSync(join(dir, ".gitignore"), "ignored.txt\n");
  writeFileSync(join(dir, "a.txt"), "one\n");
  git(dir, "add", "--all");
  git(dir, "commit", "--quiet", "-m", "first");
  return dir;
}

afterEach(() => {
  for (const dir of dirs.splice(0)) {
    rmSync(dir, { recursive: true, force: true });
  }
});

test("reads one ref per line of the hook's input", () => {
  const input = `refs/heads/main ${SHA} refs/heads/main ${ZERO}\n(delete) ${ZERO} refs/heads/old ${SHA}\n`;
  expect(parsePushLines(input)).toEqual([
    { localRef: "refs/heads/main", localSha: SHA },
    { localRef: "(delete)", localSha: ZERO },
  ]);
});

test("a branch whose tree matches the record may be pushed", () => {
  const refs = [{ localRef: "refs/heads/main", localSha: SHA }];
  expect(checkPush(refs, "tree1", () => "tree1")).toEqual([]);
});

test("a branch whose tree differs, or a clone with no passing run, is refused", () => {
  const refs = [{ localRef: "refs/heads/feature", localSha: SHA }];
  expect(checkPush(refs, "tree1", () => "tree2")).toEqual([
    { file: "feature", message: "pnpm verify did not pass on this content. Run pnpm verify, then push again." },
  ]);
  expect(checkPush(refs, null, () => "tree1").map((problem) => problem.file)).toEqual(["feature"]);
});

test("deleting a branch and pushing a tag need no passing run", () => {
  const refs = [
    { localRef: "(delete)", localSha: ZERO },
    { localRef: "refs/tags/v1", localSha: SHA },
  ];
  expect(checkPush(refs, null, () => "tree1")).toEqual([]);
});

test("the working tree's id equals the commit's once its content is committed", () => {
  const dir = repo();
  expect(workingTree(dir)).toBe(treeOfCommit(dir, "HEAD"));
  writeFileSync(join(dir, "b.txt"), "two\n");
  const edited = workingTree(dir);
  expect(edited).not.toBe(treeOfCommit(dir, "HEAD"));
  git(dir, "add", "--all");
  git(dir, "commit", "--quiet", "-m", "second");
  expect(treeOfCommit(dir, "HEAD")).toBe(edited);
});

test("ignored files do not change the working tree's id, and the real index is untouched", () => {
  const dir = repo();
  writeFileSync(join(dir, "ignored.txt"), "scratch\n");
  writeFileSync(join(dir, "new.txt"), "untracked\n");
  workingTree(dir);
  expect(git(dir, "status", "--porcelain")).toBe("?? new.txt");
  git(dir, "clean", "--quiet", "-f", "new.txt");
  expect(workingTree(dir)).toBe(treeOfCommit(dir, "HEAD"));
});

test("the record round-trips through the clone's git directory", () => {
  const dir = repo();
  expect(readRecord(dir)).toBeNull();
  writeRecord(dir, "tree1");
  expect(readRecord(dir)).toBe("tree1");
  expect(git(dir, "status", "--porcelain")).toBe("");
});

test("the record also works in a linked worktree, whose git directory is elsewhere", () => {
  const dir = repo();
  const worktree = mkdtempSync(join(tmpdir(), "topset-worktree-"));
  dirs.push(worktree);
  git(dir, "worktree", "add", "--quiet", "--detach", join(worktree, "tree"));
  const linked = join(worktree, "tree");
  expect(readRecord(linked)).toBeNull();
  writeRecord(linked, "tree2");
  expect(readRecord(linked)).toBe("tree2");
});

test("the hook end to end: a push is refused until the pushed content passed", () => {
  const dir = repo();
  const remote = mkdtempSync(join(tmpdir(), "topset-remote-"));
  dirs.push(remote);
  git(remote, "init", "--quiet", "--bare");
  const hooks = join(remote, "test-hooks");
  const script = join(import.meta.dirname, "..", "prePush.ts");
  git(dir, "config", "core.hooksPath", hooks);
  mkdirSync(hooks);
  writeFileSync(join(hooks, "pre-push"), `#!/bin/sh\nexec node ${script} "$@"\n`, { mode: 0o755 });
  const push = (): ReturnType<typeof spawnSync> =>
    spawnSync("git", ["push", "--quiet", remote, "main"], { cwd: dir, encoding: "utf8" });
  const refused = push();
  expect(refused.status).not.toBe(0);
  expect(refused.stderr).toContain("pnpm verify has not passed in this clone");
  writeRecord(dir, workingTree(dir));
  expect(push().status).toBe(0);
  writeFileSync(join(dir, "a.txt"), "edited after verify\n");
  git(dir, "commit", "--quiet", "-am", "after verify");
  expect(push().status).not.toBe(0);
});

test("the install step and the hook must both exist", () => {
  expect(checkHookSetup("node scripts/installHooks.ts", true)).toEqual([]);
  expect(checkHookSetup(undefined, false).map((problem) => problem.file)).toEqual([
    "package.json",
    "scripts/hooks/pre-push",
  ]);
});
