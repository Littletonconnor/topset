// Writes the edge-case lifters' recorded year to the file named on the
// command line, for the Swift suite to replay. scripts/xcode.sh and
// scripts/linux.sh run it before the Swift tests, so the recording always
// comes from the TypeScript on the same commit:
//
//   node packages/training/test/writeSimLifters.ts apps/ios/build/sim-lifters.json
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { runEdgeLifters } from "./simLifters.ts";

const [out] = process.argv.slice(2);
if (out === undefined) {
  throw new Error("Name the file to write: node packages/training/test/writeSimLifters.ts <file>");
}
const file = resolve(out);
mkdirSync(dirname(file), { recursive: true });
writeFileSync(file, JSON.stringify(runEdgeLifters().document));
