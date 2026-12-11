// gen:check for the API: Drizzle Kit must find nothing to migrate, so every
// table change in src/db/ has its committed migration (RFC 0010, part 1).
import { spawnSync } from "node:child_process";

const result = spawnSync("pnpm", ["exec", "drizzle-kit", "generate"], { encoding: "utf8" });
const output = `${result.stdout}${result.stderr}`;
if (result.status !== 0 || !output.includes("No schema changes")) {
  console.error(output);
  console.error(
    "gen:check: src/db/ changed without a migration. Drizzle Kit just wrote one into db/migrations/; review and commit it.",
  );
  process.exitCode = 1;
} else {
  console.log("gen:check: migrations match src/db/.");
}
