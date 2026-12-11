// pnpm new:rfc <slug> | new:tool <name> | new:entity <Name> <prefix> | new:migration <slug>
// Creates a new piece of the codebase in its one home, wired into everything
// that must know it exists (RFC 0002, part 6), then formats what it touched.
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { planEntity } from "./src/generators/entity.ts";
import { planRfc } from "./src/generators/rfc.ts";
import { applyEdit } from "./src/generators/scaffold.ts";
import type { Plan } from "./src/generators/scaffold.ts";
import { SCHEMA_TOOLS, planTool } from "./src/generators/tool.ts";

const root = fileURLToPath(new URL("..", import.meta.url));
const read = (path: string) => readFileSync(join(root, path), "utf8");
const USAGE = "Usage: pnpm new:rfc <slug> | new:tool <name> | new:entity <Name> <prefix> | new:migration <slug>";

function run(command: string, args: readonly string[], cwd = root): void {
  const result = spawnSync(command, args, { cwd, stdio: "inherit" });
  if (result.status !== 0) {
    throw new Error(`${command} ${args.join(" ")} failed.`);
  }
}

function plan(kind: string, args: readonly string[]): Plan {
  const [first = "", second = ""] = args;
  if (kind === "rfc") {
    return planRfc(
      first,
      readdirSync(join(root, "rfc")).map((file) => `rfc/${file}`),
      read("rfc/TEMPLATE.md"),
    );
  }
  if (kind === "entity") {
    return planEntity(first, second, read("packages/schema/src/ids.ts"));
  }
  if (kind === "tool") {
    const folder = "packages/schema/src/mcp";
    const sources = Object.fromEntries(
      readdirSync(join(root, folder)).map((file) => [`${folder}/${file}`, read(`${folder}/${file}`)]),
    );
    return planTool(first, sources, read(SCHEMA_TOOLS));
  }
  throw new Error(USAGE);
}

function apply({ files, edits }: Plan): string[] {
  const taken = files.filter((file) => existsSync(join(root, file.path)));
  if (taken.length > 0) {
    throw new Error(`Already exists: ${taken.map((file) => file.path).join(", ")}. Nothing was written.`);
  }
  const edited = new Map<string, string>();
  for (const edit of edits) {
    edited.set(edit.path, applyEdit(edited.get(edit.path) ?? read(edit.path), edit));
  }
  for (const file of files) {
    mkdirSync(dirname(join(root, file.path)), { recursive: true });
    writeFileSync(join(root, file.path), file.content);
  }
  for (const [path, text] of edited) {
    writeFileSync(join(root, path), text);
  }
  return [...files.map((file) => file.path), ...edited.keys()];
}

function main(): void {
  const [kind = "", ...args] = process.argv.slice(2);
  if (kind === "migration") {
    if (!/^[a-z0-9]+(_[a-z0-9]+)*$/.test(args[0] ?? "")) {
      throw new Error("Name the migration in snake_case: backfill_rpe.");
    }
    run("pnpm", ["exec", "drizzle-kit", "generate", "--custom", `--name=${args[0] ?? ""}`], join(root, "apps/api"));
    console.log("new:migration: write the SQL in the new file under apps/api/db/migrations/.");
    return;
  }
  const result = plan(kind, args);
  const touched = apply(result);
  if (result.migration !== undefined) {
    run("pnpm", ["--filter", "@topset/schema", "gen"]);
    run("pnpm", ["exec", "drizzle-kit", "generate", `--name=${result.migration}`], join(root, "apps/api"));
  }
  run("pnpm", ["exec", "oxfmt", ...touched.filter((path) => /\.(ts|json|md)$/.test(path))]);
  console.log(`new:${kind}: wrote ${touched.join(", ")}`);
  for (const step of result.next) {
    console.log(`  next: ${step}`);
  }
}

try {
  main();
} catch (error) {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
}
