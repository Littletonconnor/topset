// pnpm db:rehearse <released checkout>: tries a release on a copy before it
// reaches lifters. The version lifters have now makes a database and fills it;
// this version's migrations then run on it, as they will on the real one.
//
// Three things must hold, because a deploy runs both versions side by side for
// a minute: the released server still answers on the new database, this server
// answers on it too, and every workout is still there. A change that removes
// something the released server reads ships in two releases: first stop reading
// it, then remove it.
import { spawnSync } from "node:child_process";
import path from "node:path";
import { pathToFileURL } from "node:url";
import postgres from "postgres";
import { SessionList } from "@topset/schema/routes.ts";
import { devToken } from "../src/services/auth.ts";
import { listening, startServer } from "./localServer.ts";
import { seededAthleteId } from "./seeds/build.ts";

const RELEASED_PORT = 8811;
const NEXT_PORT = 8812;
/** What a lifter would never forgive losing. Counted before and after the migrations. */
const KEPT = ["athletes", "programs", "program_versions", "sessions", "session_exercises", "sets", "notes", "metrics"];
const READS = ["/v1/me", "/v1/latest", "/v1/programs", "/v1/friends", "/v1/friends/leaderboard"];

const [releasedPath] = process.argv.slice(2);
if (releasedPath === undefined) {
  throw new Error("Name the folder that holds the released version.");
}
const released = pathToFileURL(`${path.resolve(releasedPath)}/`);
const next = new URL("../../../", import.meta.url);

const url = new URL(process.env.DATABASE_URL ?? "postgres://topset:topset@localhost:5432/topset_dev");
url.pathname = "/topset_rehearsal";
if (url.hostname !== "localhost" && url.hostname !== "127.0.0.1") {
  throw new Error("db:rehearse only runs against a database on this machine.");
}

/** Runs one of a checkout's own API scripts on the rehearsal database. */
function run(checkout: URL, script: string, ...args: readonly string[]): void {
  const { status } = spawnSync(process.execPath, [script, ...args], {
    cwd: new URL("apps/api/", checkout),
    stdio: "inherit",
    env: { ...process.env, DATABASE_URL: url.toString() },
  });
  if (status !== 0) {
    throw new Error(`${script} failed`);
  }
}

async function countKept(): Promise<ReadonlyMap<string, number>> {
  const sql = postgres(url.toString(), { max: 1 });
  const counts = await Promise.all(
    KEPT.map(async (table) => {
      const [row] = await sql<{ n: number }[]>`select count(*)::int as n from ${sql(`topset.${table}`)}`;
      return [table, row?.n ?? 0] as const;
    }),
  );
  await sql.end({ timeout: 5 });
  return new Map(counts);
}

/** Opens each screen's data and saves a workout, the way a phone does. Answers what went wrong. */
async function problemsOn(port: number, version: string): Promise<string[]> {
  const headers = { authorization: `Bearer ${devToken(seededAthleteId(1))}`, "content-type": "application/json" };
  const ask = async (route: string, init: RequestInit = {}) =>
    fetch(`http://127.0.0.1:${port}${route}`, { ...init, headers });
  const answers = await Promise.all(READS.map(async (route) => ({ route, status: (await ask(route)).status })));
  const today = new Date();
  const from = new Date(today.getTime() - 28 * 24 * 60 * 60 * 1000);
  const range = `from=${from.toISOString().slice(0, 10)}&to=${today.toISOString().slice(0, 10)}`;
  const list = SessionList.safeParse(await (await ask(`/v1/sessions?${range}`)).json());
  const workout = list.data?.sessions.at(-1);
  if (workout === undefined) {
    return [`${version} server: the lifter's workouts don't open`];
  }
  const saved = await ask(`/v1/sessions/${workout.id}`, { method: "PUT", body: JSON.stringify(workout) });
  return [...answers, { route: "saving a workout", status: saved.status }]
    .filter(({ status }) => status >= 400)
    .map(({ route, status }) => `${version} server: ${route} answered ${status}`);
}

run(released, "scripts/dbReset.ts", "--seed", "week3");
const before = await countKept();
const poolMax = "5";
const servers = [startServer({ port: RELEASED_PORT, databaseUrl: url.toString(), poolMax, checkout: released })];
try {
  await listening(RELEASED_PORT);
  const already = await problemsOn(RELEASED_PORT, "released");
  run(next, "scripts/migrate.ts");
  const after = await countKept();
  const lost = KEPT.filter((table) => (after.get(table) ?? 0) < (before.get(table) ?? 0));
  const releasedProblems = await problemsOn(RELEASED_PORT, "released");
  servers.push(startServer({ port: NEXT_PORT, databaseUrl: url.toString(), poolMax, checkout: next }));
  await listening(NEXT_PORT);
  const problems = [
    ...lost.map((table) => `the migrations removed rows from ${table}`),
    // What the released server already got wrong isn't this release's doing.
    ...releasedProblems.filter((problem) => !already.includes(problem)),
    ...(await problemsOn(NEXT_PORT, "new")),
  ];
  for (const problem of problems) {
    console.error(`db:rehearse: ${problem}`);
  }
  console.log(problems.length === 0 ? "db:rehearse: safe to release." : "db:rehearse: not safe to release.");
  process.exitCode = problems.length === 0 ? 0 : 1;
} finally {
  for (const server of servers) {
    server.kill("SIGTERM");
  }
}
