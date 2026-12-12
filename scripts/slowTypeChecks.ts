// Prints the slowest Swift type checks in a build log written by
// `scripts/xcode.sh slowest`: `node scripts/slowTypeChecks.ts <log> [ms]`.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { slowTypeChecks } from "./src/slowTypeChecks.ts";

const [log, atLeast = "50"] = process.argv.slice(2);
if (log === undefined) {
  process.stderr.write("usage: node scripts/slowTypeChecks.ts <build log> [min ms]\n");
  process.exit(64);
}
const root = fileURLToPath(new URL("../apps/ios/Packages/TopsetKit/", import.meta.url));
const found = slowTypeChecks(readFileSync(log, "utf8"), { atLeastMs: Number(atLeast), root, limit: 30 });
process.stdout.write(
  found.length === 0
    ? `No type check took ${atLeast} ms or more.\n`
    : found.map((check) => `${check.ms.toFixed(1).padStart(8)} ms  ${check.where}  ${check.what}\n`).join(""),
);
