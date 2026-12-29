// pnpm db:load: fills a local database with 10,000 lifters, starts the real
// server on it and plays the phones of the lifters who have the app open, so a
// change can be measured at a size Topset hasn't reached yet.
//
//   --open 500     phones open at once: one lifter in twenty, a busy evening
//   --seconds 40   how long they stay open
//   --servers 1    how many copies of the server share the phones
//   --pool 5       database connections each server opens
//   --keep         use the lifters the last run made
//
// Local only: it makes its own database, topset_load, and refuses any host but this machine.
import { parseArgs } from "node:util";
import postgres from "postgres";
import { Session } from "@topset/schema/log.ts";
import { openDatabase } from "../src/db/client.ts";
import { migrateDatabase } from "../src/db/migrate.ts";
import { devToken } from "../src/services/auth.ts";
import { listening, startServer } from "./localServer.ts";
import { LoadTimes } from "./loadTimes.ts";
import { seededAthleteId } from "./seeds/build.ts";
import { fillLifters } from "./seeds/crowd.ts";

const checkout = new URL("../../../", import.meta.url);
const LIFTERS = 10_000;
/** Lifters with six months of training, whose phones the run opens; the rest signed up and trained for two weeks. */
const REGULARS = 2000;
/** Friends with each other, all with six years of training: Topset at its limits. */
const VETERANS = 51;
const MINUTE_MS = 60_000;
/** A set every two and a half minutes, and each one saves the workout. */
const SETS_A_MINUTE = 0.4;
/** How often one open phone looks at each Friends page. */
const FRIENDS_A_MINUTE = 0.1;
const FIRST_PORT = 8801;

const { values } = parseArgs({
  options: {
    open: { type: "string", default: "500" },
    seconds: { type: "string", default: "40" },
    servers: { type: "string", default: "1" },
    pool: { type: "string", default: "5" },
    keep: { type: "boolean", default: false },
  },
});
const open = Number(values.open);
const seconds = Number(values.seconds);
const servers = Number(values.servers);

const url = new URL(process.env.DATABASE_URL ?? "postgres://topset:topset@localhost:5432/topset_dev");
url.pathname = "/topset_load";

const times = new LoadTimes();

async function fill(): Promise<void> {
  const admin = new URL(url);
  admin.pathname = "/postgres";
  const sql = postgres(admin.toString(), { max: 1, onnotice: () => undefined });
  await sql`drop database if exists topset_load with (force)`;
  await sql`create database topset_load`;
  await sql.end({ timeout: 5 });
  await migrateDatabase(url.toString());
  const { db, close } = openDatabase({ url: url.toString(), poolMax: 1 });
  await fillLifters(db, { lifters: LIFTERS, regulars: REGULARS, veterans: VETERANS });
  await close();
}

interface Call extends Pick<RequestInit, "method" | "body"> {
  /** What the lifter did, as the results name it. */
  readonly name: string;
  readonly phone: number;
  readonly path: string;
}

/** One call from a phone, timed whether or not it worked. */
async function call({ name, phone, path, ...init }: Call): Promise<Response | null> {
  const port = FIRST_PORT + Math.floor(Math.random() * servers);
  const headers = { authorization: `Bearer ${devToken(seededAthleteId(phone))}`, "content-type": "application/json" };
  const started = performance.now();
  const answer = await fetch(`http://127.0.0.1:${port}${path}`, { ...init, headers }).catch(() => null);
  const body = answer === null ? null : await answer.arrayBuffer();
  const worked = answer?.ok === true;
  times.add(name, performance.now() - started, worked);
  if (!worked) {
    return null;
  }
  return new Response(answer.status === 204 ? null : body, { status: answer.status });
}

/** What one lifter's phone does, once each, spread over the run at the rates above. */
async function phoneRun(phone: number): Promise<void> {
  const until = performance.now() + seconds * 1000;
  const every = async (perMinute: number, act: () => Promise<unknown>) => {
    const gap = MINUTE_MS / perMinute;
    const turn = async (at: number): Promise<void> => {
      if (at >= until) {
        return;
      }
      await new Promise((resolve) => {
        setTimeout(resolve, Math.max(0, at - performance.now()));
      });
      await act();
      await turn(at + gap);
    };
    await turn(performance.now() + Math.random() * gap);
  };
  let workout: Session | null = null;
  const saveSet = async () => {
    if (workout === null) {
      const today = new Date().toISOString().slice(0, 10);
      const found = await call({
        name: "open the week",
        phone,
        path: `/v1/sessions?from=${weekBefore(today)}&to=${today}`,
      });
      const body: unknown = found === null ? null : await found.json();
      workout =
        typeof body === "object" && body !== null && "sessions" in body && Array.isArray(body.sessions)
          ? Session.parse(body.sessions.at(-1))
          : null;
    }
    if (workout !== null) {
      await call({
        name: "save a set",
        phone,
        path: `/v1/sessions/${workout.id}`,
        method: "PUT",
        body: JSON.stringify(workout),
      });
    }
  };
  await Promise.all([
    every(1, async () => call({ name: "keep fresh", phone, path: "/v1/latest" })),
    every(SETS_A_MINUTE, saveSet),
    every(FRIENDS_A_MINUTE, async () => call({ name: "open Friends", phone, path: "/v1/friends" })),
    every(FRIENDS_A_MINUTE, async () => call({ name: "open the leaderboard", phone, path: "/v1/friends/leaderboard" })),
  ]);
}

/** A week before a date. */
function weekBefore(date: string): string {
  return new Date(Date.parse(date) - 7 * 24 * 60 * MINUTE_MS).toISOString().slice(0, 10);
}

if (url.hostname !== "localhost" && url.hostname !== "127.0.0.1") {
  throw new Error("db:load only runs against a database on this machine.");
}
if (!values.keep) {
  const started = performance.now();
  await fill();
  console.log(`db:load: ${LIFTERS} lifters made in ${Math.round((performance.now() - started) / 1000)} s.`);
}
const running = Array.from({ length: servers }, (_, index) =>
  startServer({ port: FIRST_PORT + index, databaseUrl: url.toString(), poolMax: values.pool, checkout }),
);
try {
  await Promise.all(running.map(async (_, index) => listening(FIRST_PORT + index)));
  await Promise.all(Array.from({ length: open }, async (_, index) => phoneRun(index + 1)));
  console.log(`db:load: ${open} phones open for ${seconds} s.`);
  console.log(times.report(seconds));
} finally {
  for (const server of running) {
    server.kill("SIGTERM");
  }
}
