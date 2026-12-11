// The files the checks look at: everything git tracks or would track, so
// ignored build output and node_modules never count.
import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

export interface Repo {
  readonly root: string;
  /** Paths relative to the root, with forward slashes. */
  readonly files: readonly string[];
  readonly read: (file: string) => string;
  readonly exists: (file: string) => boolean;
}

export function openRepo(root: string): Repo {
  const listed = execFileSync("git", ["ls-files", "--cached", "--others", "--exclude-standard", "-z"], {
    cwd: root,
    encoding: "utf8",
  });
  const files = listed.split("\0").filter((file) => file !== "" && existsSync(join(root, file)));
  return {
    root,
    files,
    read: (file) => readFileSync(join(root, file), "utf8"),
    exists: (file) => existsSync(join(root, file)),
  };
}
