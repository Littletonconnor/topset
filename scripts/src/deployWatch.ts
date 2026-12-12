// Railway deploys the API only when a merge touches one of the watch patterns
// in .railway/railway.ts. Each workspace package the API imports at run time,
// directly or through another package, needs its own pattern there, or a
// change to it would merge without reaching the server.
import type { Problem } from "./problem.ts";
import { isRecord } from "./ratchets.ts";

export const RAILWAY_FILE = ".railway/railway.ts";
const API_MANIFEST = "apps/api/package.json";

/** The string literals in the file's `watchPatterns: [...]` array. */
export function parseWatchPatterns(source: string): string[] {
  const list = /watchPatterns:\s*\[([^\]]*)\]/.exec(source)?.[1] ?? "";
  return [...list.matchAll(/"([^"]*)"/g)].map((match) => match[1] ?? "");
}

function workspaceDependencies(manifest: unknown): string[] {
  if (!isRecord(manifest) || !isRecord(manifest.dependencies)) {
    return [];
  }
  return Object.entries(manifest.dependencies)
    .filter(([, version]) => version === "workspace:*")
    .map(([name]) => name);
}

export function checkDeployWatch(files: readonly string[], read: (file: string) => string): Problem[] {
  if (!files.includes(RAILWAY_FILE) || !files.includes(API_MANIFEST)) {
    return [];
  }
  const folders = new Map<string, string>();
  for (const file of files.filter((path) => /^(apps|packages)\/[^/]+\/package\.json$/.test(path))) {
    const manifest: unknown = JSON.parse(read(file));
    if (isRecord(manifest) && typeof manifest.name === "string") {
      folders.set(manifest.name, file.slice(0, -"/package.json".length));
    }
  }
  const reached = new Set<string>();
  const pending = workspaceDependencies(JSON.parse(read(API_MANIFEST)));
  for (let name = pending.pop(); name !== undefined; name = pending.pop()) {
    const folder = folders.get(name);
    if (folder === undefined || reached.has(folder)) {
      continue;
    }
    reached.add(folder);
    pending.push(...workspaceDependencies(JSON.parse(read(`${folder}/package.json`))));
  }
  const patterns = new Set(parseWatchPatterns(read(RAILWAY_FILE)));
  return [...reached]
    .filter((folder) => !patterns.has(`/${folder}/**`))
    .toSorted()
    .map((folder) => ({
      file: RAILWAY_FILE,
      message: `The API imports ${folder} at run time, so add "/${folder}/**" to watchPatterns, or a change there never deploys.`,
    }));
}
