// Starts a whole copy of the API on this machine, for the load test and the release rehearsal.
import { spawn } from "node:child_process";
import type { ChildProcess } from "node:child_process";
import { setTimeout as sleep } from "node:timers/promises";

const START_TRIES = 100;

export interface LocalServer {
  readonly port: number;
  readonly databaseUrl: string;
  readonly poolMax: string;
  /** The checkout whose server runs: this one, or the released one. */
  readonly checkout: URL;
}

/** Runs the server with dev sign-in, its log lines dropped and its errors shown. */
export function startServer({ port, databaseUrl, poolMax, checkout }: LocalServer): ChildProcess {
  return spawn(process.execPath, ["src/main.ts"], {
    cwd: new URL("apps/api/", checkout),
    stdio: ["ignore", "ignore", "inherit"],
    env: {
      ...process.env,
      NODE_ENV: "development",
      AUTH_MODE: "dev",
      LOG_FILE: undefined,
      PORT: String(port),
      DATABASE_URL: databaseUrl,
      DATABASE_POOL_MAX: poolMax,
    },
  });
}

/** Waits until the server answers its health check, for up to ten seconds. */
export async function listening(port: number, tries = START_TRIES): Promise<void> {
  const up = await fetch(`http://127.0.0.1:${port}/healthz`).catch(() => null);
  if (up?.ok === true) {
    return;
  }
  if (tries === 0) {
    throw new Error(`The server on port ${port} did not start`);
  }
  await sleep(100);
  await listening(port, tries - 1);
}
