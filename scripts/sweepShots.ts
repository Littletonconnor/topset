// Saves the newest finished Sweep run on main from its job log: every
// screenshot as <screen>-<appearance>-<text size>.jpg, every accessibility
// audit in audits.txt and the run's other ios lines in notes.txt. The job log
// carries them because Actions artifacts are not reachable from every
// machine. `pnpm ios:shots [run id] [folder]`; needs `gh` signed in.
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { readSweepLog } from "./src/sweepLog.ts";

function gh(path: string, jq?: string): string {
  const args = jq === undefined ? ["api", path] : ["api", path, "--jq", jq];
  return execFileSync("gh", args, { encoding: "utf8", maxBuffer: 512 * 1024 * 1024 }).trim();
}

const [runArg, folderArg] = process.argv.slice(2);
const runId =
  runArg ??
  gh(
    "repos/{owner}/{repo}/actions/workflows/sweep.yml/runs?branch=main&status=completed&per_page=1",
    ".workflow_runs[0].id // empty",
  );
if (runId === "") {
  process.stderr.write("No finished Sweep run on main yet.\n");
  process.exit(1);
}
const jobId = gh(
  `repos/{owner}/{repo}/actions/runs/${runId}/jobs`,
  '[.jobs[] | select(.name == "sweep")][0].id // empty',
);
if (jobId === "") {
  process.stderr.write(`Sweep run ${runId} has no job.\n`);
  process.exit(1);
}
const sweep = readSweepLog(gh(`repos/{owner}/{repo}/actions/jobs/${jobId}/logs`));

if (sweep.shots.length === 0) {
  process.stderr.write(`Sweep run ${runId} printed no screenshots; the app may not have built. Read its job log.\n`);
  process.exit(1);
}
// Only a folder this script wrote (it holds notes.txt) is ever cleared, and only of what it writes.
const folder = resolve(folderArg ?? "apps/ios/build/sweep-shots");
if (existsSync(folder) && readdirSync(folder).length > 0 && !existsSync(join(folder, "notes.txt"))) {
  process.stderr.write(`${folder} holds other files; pass an empty or new folder.\n`);
  process.exit(1);
}
mkdirSync(folder, { recursive: true });
for (const old of readdirSync(folder).filter((file) => file.endsWith(".jpg"))) {
  rmSync(join(folder, old));
}
for (const shot of sweep.shots) {
  writeFileSync(join(folder, `${shot.name}.jpg`), shot.jpeg);
}
writeFileSync(
  join(folder, "audits.txt"),
  sweep.audits.map((audit) => `${audit.name}: ${audit.issues.length} issues\n${audit.issues.join("\n")}\n`).join("\n"),
);
writeFileSync(join(folder, "notes.txt"), `${sweep.notes.join("\n")}\n`);
process.stdout.write(
  `Sweep run ${runId}: ${sweep.shots.length} screenshots, ${sweep.audits.length} audits with issues, in ${folder}\n`,
);
