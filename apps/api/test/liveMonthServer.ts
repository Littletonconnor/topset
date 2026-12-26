// The server behind apps/ios's LiveMonthTests: the real API over its own
// database, a stand-in for Supabase's email codes, and between them and the phone
// a signal that comes and goes. The UI test writes what day it is and how good
// the signal is into the folder named by MONTH_FOLDER. `scripts/xcode.sh month`
// starts it; it stops with a SIGTERM and drops its database.
import { randomUUID } from "node:crypto";
import { appendFileSync, existsSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import type { IncomingMessage, ServerResponse } from "node:http";
import { setTimeout as wait } from "node:timers/promises";
import { sessions } from "../src/db/sessions.ts";
import { createLogger } from "../src/log.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { createTestDatabase } from "./database.ts";
import { sendCoachProgram } from "./liveMonthCoach.ts";
import { serveApp } from "./serve.ts";

const folder = process.env.MONTH_FOLDER ?? "/tmp/topset-month";
const port = Number(process.env.MONTH_PORT ?? 8790);
const USER = "0c5d1a3e-7a41-4a55-9d3c-5b1f0e2a9c44";
const TOKEN = `month.${USER}`;
const CLAIMS = { sub: USER, clientId: null, email: "sam@example.com" };

/** Seconds the phone's clock is ahead of this machine's. */
function ahead(): number {
  try {
    return readFileSync(`${folder}/clock`).readDoubleLE(0);
  } catch {
    return 0;
  }
}

const now = () => new Date(Date.now() + ahead() * 1000);

function signal(): string {
  try {
    return readFileSync(`${folder}/signal`, "utf8").trim();
  } catch {
    return "good";
  }
}

const note = (what: string) => {
  appendFileSync(`${folder}/server.log`, `${now().toISOString()} ${what}\n`);
};

const database = await createTestDatabase();
const deps = { db: database.deps.db, now };
const logger = createLogger({
  write: (line) => {
    appendFileSync(`${folder}/api.log`, line);
  },
});
const api = await serveApp(deps, logger, {
  signIn: {
    mode: "supabase",
    verify: async (token) => {
      await wait(0);
      return token === TOKEN ? CLAIMS : null;
    },
  },
});

/** Supabase Auth's answer to a code or a refresh token. */
const session = () => ({
  access_token: TOKEN,
  refresh_token: randomUUID(),
  expires_in: 3600,
  expires_at: Math.floor(now().getTime() / 1000) + 3600,
  user: { id: USER, email: "sam@example.com" },
});

/** Every workout the server holds, for comparing with what the phone logged. */
async function held() {
  const rows = await deps.db.select().from(sessions);
  return rows.map((row) => ({ id: row.id, name: row.name, started_at: row.startedAt, deleted_at: row.deletedAt }));
}

const answers: Readonly<Record<string, () => unknown>> = {
  "/auth/v1/otp": () => ({}),
  "/auth/v1/verify": session,
  "/auth/v1/token": session,
  "/auth/v1/logout": () => ({}),
};

/** What the test asks for itself, as a word in the file "question"; the answer goes in "answer". */
const questions: Readonly<Record<string, () => Promise<unknown>>> = {
  held,
  coach: async () => sendCoachProgram(deps, athleteIdForUser(USER)),
};

async function answerTest(): Promise<void> {
  const file = `${folder}/question`;
  if (!existsSync(file)) {
    return;
  }
  const question = readFileSync(file, "utf8").trim();
  rmSync(file);
  const reply = await questions[question]?.();
  // Renamed into place, so the test never reads half of it.
  writeFileSync(`${folder}/answer.part`, JSON.stringify(reply ?? null));
  renameSync(`${folder}/answer.part`, `${folder}/answer`);
}

async function bodyOf(request: IncomingMessage): Promise<Buffer> {
  const parts: Buffer[] = [];
  for await (const part of request) {
    parts.push(part as Buffer);
  }
  return Buffer.concat(parts);
}

async function answer(request: IncomingMessage, body: Buffer, path: string) {
  const own = answers[path];
  if (own !== undefined) {
    return { status: 200, type: "application/json", body: Buffer.from(JSON.stringify(await own())) };
  }
  const headers = Object.fromEntries(
    Object.entries(request.headers).filter(([name]) => !["host", "connection", "content-length"].includes(name)),
  ) as Record<string, string>;
  const method = request.method ?? "GET";
  const reply = await fetch(`${api.url}${request.url ?? "/"}`, {
    method,
    headers,
    ...(method === "GET" || method === "HEAD" ? {} : { body: new Uint8Array(body) }),
  });
  return {
    status: reply.status,
    type: reply.headers.get("content-type") ?? "application/json",
    body: Buffer.from(await reply.arrayBuffer()),
  };
}

let requests = 0;

/**
 * What a bad signal does to the nth request: lost on the way there, lost on the
 * way back (the server has it and the phone can't know), slow, or through.
 */
const BAD = ["lost", "through", "unheard", "slow", "unheard", "lost", "slow", "through"] as const;

async function handle(request: IncomingMessage, response: ServerResponse): Promise<void> {
  const { method = "GET", url = "/" } = request;
  const path = new URL(url, "http://phone").pathname;
  const strength = signal();
  requests += 1;
  const fate = strength === "bad" ? BAD[requests % BAD.length] : "through";
  if (strength === "none" || fate === "lost") {
    note(`${strength} ${fate} ${method} ${path}`);
    request.socket.destroy();
    return;
  }
  const body = await bodyOf(request);
  if (fate === "slow") {
    await wait(3000);
  }
  const reply = await answer(request, body, path);
  const wrong = reply.status >= 400 ? ` ${reply.body.toString("utf8").slice(0, 600)}` : "";
  note(`${strength} ${fate} ${method} ${url} ${String(reply.status)}${wrong}`);
  if (fate === "unheard") {
    request.socket.destroy();
    return;
  }
  response.writeHead(reply.status, { "content-type": reply.type }).end(reply.body);
}

const server = createServer((request, response) => {
  handle(request, response).catch((error: unknown) => {
    note(`failed ${String(error)}`);
    request.socket.destroy();
  });
});
server.listen(port, "127.0.0.1", () => {
  note("listening");
});

const asking = setInterval(() => {
  answerTest().catch((error: unknown) => {
    note(`failed ${String(error)}`);
  });
}, 200);

async function stop(): Promise<never> {
  clearInterval(asking);
  server.close();
  await api.close();
  await database.drop();
  process.exit(0);
}

process.on("SIGTERM", () => {
  stop().catch(() => process.exit(1));
});
