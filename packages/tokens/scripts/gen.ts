// Writes DesignSystem's Tokens.swift from tokens.json. With --check, writes
// nothing and fails if the committed file is stale.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { swiftTokens } from "../src/swiftTokens.ts";
import { parseTokens } from "../src/tokens.ts";

const source = new URL("../tokens.json", import.meta.url);
const target = new URL(
  "../../../apps/ios/Packages/TopsetKit/Sources/DesignSystem/Generated/Tokens.swift",
  import.meta.url,
);
const text = swiftTokens(parseTokens(JSON.parse(readFileSync(source, "utf8"))));

if (process.argv.includes("--check")) {
  const current = existsSync(target) ? readFileSync(target, "utf8") : null;
  if (current !== text) {
    console.error(
      "Stale generated file: apps/ios/Packages/TopsetKit/Sources/DesignSystem/Generated/Tokens.swift. Run pnpm gen and commit the result.",
    );
    process.exitCode = 1;
  }
} else {
  mkdirSync(dirname(fileURLToPath(target)), { recursive: true });
  writeFileSync(target, text);
}
