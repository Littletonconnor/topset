// pnpm pictures:same <file>...: the author's word that a design system file
// still draws every component whose picture was kept exactly as before. It
// holds for the file as it is now; the next change asks again.
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";
import { fileURLToPath } from "node:url";
import { SAME_FILE, drawnCode, parseSame } from "./src/componentPictures.ts";

const DESIGN = "apps/ios/Packages/TopsetKit/Sources/DesignSystem/";
const root = fileURLToPath(new URL("..", import.meta.url));
const files = process.argv.slice(2);

if (files.length === 0 || files.some((file) => !file.startsWith(DESIGN) || !existsSync(join(root, file)))) {
  process.stderr.write(`pictures:same: name one or more files in ${DESIGN}, from the repo root.\n`);
  process.exitCode = 1;
} else {
  const path = join(root, SAME_FILE);
  const said = parseSame(existsSync(path) ? readFileSync(path, "utf8") : "{}");
  for (const file of files) {
    said[file.slice(DESIGN.length)] = drawnCode(readFileSync(join(root, file), "utf8"));
  }
  const sorted = Object.fromEntries(Object.entries(said).toSorted(([one], [other]) => (one < other ? -1 : 1)));
  writeFileSync(path, `${JSON.stringify(sorted, null, 2)}\n`);
  console.log(`pictures:same: noted ${files.map((file) => basename(file)).join(", ")}. Commit ${SAME_FILE}.`);
}
