import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { expect, test } from "vitest";
import { openRepo } from "./repoFiles.ts";

test("a path exists when git would keep it, not when a build left it behind", () => {
  const root = mkdtempSync(join(tmpdir(), "topset-repo-"));
  execFileSync("git", ["init", "-q"], { cwd: root });
  mkdirSync(join(root, "site/src"), { recursive: true });
  mkdirSync(join(root, "site/out"));
  writeFileSync(join(root, ".gitignore"), "out/\n");
  writeFileSync(join(root, "site/src/page.ts"), "");
  writeFileSync(join(root, "site/out/index.html"), "");
  const { exists } = openRepo(root);
  rmSync(root, { recursive: true });
  expect(["site", "site/src", "site/src/page.ts"].filter((path) => !exists(path))).toEqual([]);
  expect(["site/out", "site/out/index.html", "site/sr"].filter((path) => exists(path))).toEqual([]);
});
