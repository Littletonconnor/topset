// Writes DesignSystem's Tokens.swift and the marketing site's tokens.css from
// tokens.json. With --check, writes nothing and fails if a committed file is stale.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { cssTokens } from "../src/cssTokens.ts";
import { swiftTokens } from "../src/swiftTokens.ts";
import { parseTokens } from "../src/tokens.ts";

const tokens = parseTokens(JSON.parse(readFileSync(new URL("../tokens.json", import.meta.url), "utf8")));
const outputs = [
  {
    path: "apps/ios/Packages/TopsetKit/Sources/DesignSystem/Generated/Tokens.swift",
    text: swiftTokens(tokens),
  },
  { path: "apps/marketing/src/app/tokens.css", text: cssTokens(tokens) },
];

for (const { path, text } of outputs) {
  const target = fileURLToPath(new URL(`../../../${path}`, import.meta.url));
  if (!process.argv.includes("--check")) {
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, text);
  } else if (!existsSync(target) || readFileSync(target, "utf8") !== text) {
    console.error(`Stale generated file: ${path}. Run pnpm gen and commit the result.`);
    process.exitCode = 1;
  }
}
