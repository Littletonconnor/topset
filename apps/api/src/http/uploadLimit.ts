// How much one lifter may send in a day, with every AI they connected. A
// request's size and rate have their own ceilings (requestLimits.ts), but at
// full size and full rate one account could still fill the database in minutes.
// The count lives in this process's memory: with two servers a lifter gets at
// most twice the limit, and a restart only starts the day again.
import type { Context } from "hono";
import { createMiddleware } from "hono/factory";
import type { Logger } from "../log.ts";
import type { HttpEnv } from "./context.ts";

/** Room for a first sign-in that sends years of workouts and every photo the account may keep. */
export const UPLOAD_BYTES_PER_DAY = 150_000_000;
const DAY_MS = 86_400_000;

/** The size of a request's body: what it says, or, for one sent in pieces, what arrived. The ceiling on one body holds. */
async function bodyBytes(c: Context<HttpEnv>): Promise<number> {
  const said = c.req.header("content-length");
  if (said !== undefined || c.req.raw.body === null) {
    return Number(said ?? 0);
  }
  return (await c.req.raw.clone().arrayBuffer()).byteLength;
}

/** Seconds until the next day starts, in UTC. */
const untilTomorrow = (at: number): number => Math.ceil((DAY_MS - (at % DAY_MS)) / 1000);

/** Counts each signed-in request's body against its lifter, and refuses the rest of the day's past the limit. */
export function uploadLimit(bytesPerDay: number, now: () => Date, logger: Logger) {
  let day = 0;
  let sent = new Map<string, number>();
  return createMiddleware<HttpEnv>(async (c, next) => {
    const at = now().getTime();
    if (Math.floor(at / DAY_MS) !== day) {
      day = Math.floor(at / DAY_MS);
      sent = new Map();
    }
    const bytes = await bodyBytes(c);
    const { athleteId } = c.get("caller");
    const total = (sent.get(athleteId) ?? 0) + bytes;
    if (bytes > 0 && total > bytesPerDay) {
      const waitS = untilTomorrow(at);
      logger.log("warn", "daily upload limit reached", { wait_s: waitS });
      c.header("Retry-After", String(waitS));
      return c.json({ error: "rate_limited", message: "That is all Topset can take in one day. Try tomorrow." }, 429);
    }
    sent.set(athleteId, total);
    await next();
    return undefined;
  });
}
