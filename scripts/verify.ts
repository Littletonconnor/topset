// pnpm verify, the definition of done: every step runs even after one fails, the
// summary names each failure, and a full pass records the content it checked so
// the pre-push hook lets exactly that content leave the clone.
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { RATCHETS_FILE } from "./src/ratchets.ts";
import { changedFiles, isGitCheckout, workingTree, writeRecord } from "./src/verifiedPush.ts";
import { summarize } from "./src/verifyRun.ts";
import type { StepResult } from "./src/verifyRun.ts";

const root = fileURLToPath(new URL("..", import.meta.url));

const STEPS: readonly { readonly name: string; readonly argv: readonly string[] }[] = [
  { name: "format", argv: ["run", "format:check"] },
  { name: "check:repo", argv: ["run", "check:repo"] },
  { name: "packages", argv: ["exec", "turbo", "run", "verify", "--continue=always"] },
  { name: "check:tests", argv: ["run", "check:tests"] },
];

const git = isGitCheckout(root);
const before = git ? workingTree(root) : null;
const started = Date.now();
const results: StepResult[] = STEPS.map(({ name, argv }) => {
  process.stdout.write(`\nverify: ${name}\n`);
  const result = spawnSync("pnpm", argv, { cwd: root, stdio: "inherit" });
  return { name, passed: result.status === 0 };
});

const summary = summarize(results, { seconds: Math.round((Date.now() - started) / 1000) });
process.stdout.write(`\n${summary.text}\n`);
process.exitCode = summary.passed ? 0 : 1;

if (summary.passed && before !== null) {
  const after = workingTree(root);
  // verify itself rewrites the ratchets file when a count improves; anything else changed under the run.
  const changed = before === after ? [] : changedFiles(root, before, after).filter((file) => file !== RATCHETS_FILE);
  if (changed.length === 0) {
    writeRecord(root, after);
    process.stdout.write("verify: this content may be pushed.\n");
  } else {
    process.stderr.write(
      `verify: files changed while it ran, so nothing was recorded. Run pnpm verify again:\n  ${changed.join("\n  ")}\n`,
    );
    process.exitCode = 1;
  }
}
