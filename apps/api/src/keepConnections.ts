// Keeps every database connection open and in use between requests. Opening one
// takes several trips to the database, and the first run of each query on it is
// slower too, so a phone opened after a quiet spell must never be the one to wait.
import { tenths } from "./requestEvent.ts";
import type { Logger } from "./log.ts";

const EVERY_MS = 60_000;
/** A connection that says nothing for this long has lost its database. The slowest query takes a tenth of it. */
const SILENT_MS = 15_000;

interface Pool {
  /** Asks for nothing on every connection at once, which opens any that closed. */
  readonly touch: () => Promise<void>;
  /** How many connections have closed since the server started. */
  readonly closed: () => number;
  /** Cuts every connection, so what waits on one fails and the next query opens another. */
  readonly cut: () => void;
}

/** Touches the pool. When nothing answers in time every connection is cut, and this throws what the cut one said. */
async function touchOrCut(pool: Pool, silentMs: number): Promise<void> {
  const giveUp = setTimeout(pool.cut, silentMs);
  try {
    await pool.touch();
  } finally {
    clearTimeout(giveUp);
  }
}

export interface Timing {
  readonly everyMs?: number;
  readonly silentMs?: number;
}

/**
 * Touches the pool every minute and says so when a connection had closed, with
 * how long opening it again took. A database that can't be reached is /healthz's
 * news, so it is a warning here. One that stopped answering without closing its
 * connections has them cut, or they would stay dead long after it came back. The timer never keeps the process alive; call
 * the result to stop it.
 */
export function keepConnections(
  pool: Pool,
  logger: Logger,
  { everyMs = EVERY_MS, silentMs = SILENT_MS }: Timing = {},
): () => void {
  let seen = pool.closed();
  const touch = async () => {
    const closed = pool.closed() - seen;
    seen += closed;
    const started = performance.now();
    await touchOrCut(pool, silentMs);
    if (closed > 0) {
      logger.log("info", "connections reopened", { closed, ms: tenths(performance.now() - started) });
    }
  };
  const timer = setInterval(() => {
    touch().catch((error: unknown) => {
      logger.log("warn", "connections not kept", { err: error });
    });
  }, everyMs);
  timer.unref();
  return () => {
    clearInterval(timer);
  };
}
