// The ceilings every request meets before any work is done for it, so a flood
// of requests costs Topset a bounded amount of CPU, memory and bandwidth:
// a largest body, a request rate per address for anything not signed in, and
// a request rate per signed-in lifter (the app and all their AIs together).
// Buckets live in this process's memory: the API runs as one replica, and a
// restart only hands each client a fresh minute.
import type { Context, MiddlewareHandler, Next } from "hono";
import { bodyLimit } from "hono/body-limit";
import type { Logger } from "../log.ts";
import type { HttpEnv } from "./context.ts";

export interface RequestLimits {
  /** Requests a minute from one address that is not signed in: pages, OAuth, failed sign-ins. */
  readonly anonymousPerMinute: number;
  /** Requests a minute from one signed-in lifter, with every AI they connected. */
  readonly lifterPerMinute: number;
  /** The largest request body, in bytes. A whole workout is a few kilobytes. */
  readonly maxBodyBytes: number;
}

export const REQUEST_LIMITS: RequestLimits = {
  anonymousPerMinute: 60,
  lifterPerMinute: 600,
  maxBodyBytes: 1_000_000,
};

/**
 * Past this many tracked clients the least recently seen are forgotten, so a
 * flood of made-up addresses can't grow memory: each forgotten client just
 * starts a fresh minute.
 */
const MAX_TRACKED = 10_000;
/** How far below the ceiling a sweep brings the map, so sweeps stay rare. */
const AFTER_SWEEP = 9000;

interface Bucket {
  tokens: number;
  at: number;
}

/**
 * Token buckets keyed by client: each holds a minute's requests and refills
 * evenly, so a burst of a minute's worth is fine and a loop is slowed to the
 * refill rate.
 */
export class Buckets {
  private readonly buckets = new Map<string, Bucket>();
  private readonly perMinute: number;
  private readonly now: () => number;

  constructor(perMinute: number, now: () => number) {
    this.perMinute = perMinute;
    this.now = now;
  }

  private filled(key: string, at: number): Bucket {
    const bucket = this.buckets.get(key);
    if (bucket === undefined) {
      return { tokens: this.perMinute, at };
    }
    const refill = (Math.max(0, at - bucket.at) / 60_000) * this.perMinute;
    return { tokens: Math.min(this.perMinute, bucket.tokens + refill), at };
  }

  /** Whole seconds until `key` may make another request; 0 when it may now. Never takes a request. */
  wait(key: string): number {
    const bucket = this.filled(key, this.now());
    return bucket.tokens >= 1 ? 0 : Math.max(1, Math.ceil(((1 - bucket.tokens) * 60) / this.perMinute));
  }

  /** Takes one request from `key`'s bucket: 0 when it was there, else the whole seconds to wait. */
  take(key: string): number {
    const at = this.now();
    const bucket = this.filled(key, at);
    const allowed = bucket.tokens >= 1;
    // Deleting first moves the key to the end, so the map runs least recently seen first.
    this.buckets.delete(key);
    this.buckets.set(key, allowed ? { tokens: bucket.tokens - 1, at } : bucket);
    if (this.buckets.size > MAX_TRACKED) {
      this.forgetOldest();
    }
    return allowed ? 0 : this.wait(key);
  }

  /** How many clients are tracked. */
  get size(): number {
    return this.buckets.size;
  }

  private forgetOldest() {
    for (const key of this.buckets.keys()) {
      if (this.buckets.size <= AFTER_SWEEP) {
        return;
      }
      this.buckets.delete(key);
    }
  }
}

/**
 * The address a request came from. Cloudflare, in front of mcp.gettopset.app,
 * names the client in CF-Connecting-IP; Railway's edge in X-Real-IP.
 */
export function clientAddress(c: Context): string {
  return c.req.header("cf-connecting-ip") ?? c.req.header("x-real-ip") ?? "unknown";
}

/** The 429 a client over its limit gets, with when to come back. */
function tooMany(c: Context, waitS: number): Response {
  c.header("Retry-After", String(waitS));
  return c.json({ error: "rate_limited", message: `Too many requests. Try again in ${waitS} seconds.` }, 429);
}

export interface Limiter {
  /** Refuses bodies over the limit with 413. */
  readonly body: MiddlewareHandler<HttpEnv>;
  /** Counts a request outside /v1 against its address; /v1 counts in sign-in. */
  readonly anonymous: MiddlewareHandler<HttpEnv>;
  /** Seconds until this address may try to sign in again; 0 when it may now. */
  readonly signInWait: (c: Context) => number;
  /** Counts a failed sign-in against its address. */
  readonly failedSignIn: (c: Context) => void;
  /** Counts a signed-in request against its lifter: seconds to wait, or 0. */
  readonly lifter: (athleteId: string) => number;
  /** A 429 for this wait. */
  readonly refuse: (c: Context, waitS: number, scope: "address" | "lifter") => Response;
}

export function requestLimiter(limits: RequestLimits, now: () => Date, logger: Logger): Limiter {
  const clock = () => now().getTime();
  const addresses = new Buckets(limits.anonymousPerMinute, clock);
  const lifters = new Buckets(limits.lifterPerMinute, clock);
  const refuse = (c: Context, waitS: number, scope: "address" | "lifter") => {
    logger.log("warn", "rate limited", { scope, wait_s: waitS });
    return tooMany(c, waitS);
  };
  return {
    body: bodyLimit({
      maxSize: limits.maxBodyBytes,
      onError: (c) => c.json({ error: "too_large", message: "The request body is too large." }, 413),
    }),
    anonymous: async (c: Context<HttpEnv>, next: Next) => {
      if (c.req.path === "/v1" || c.req.path.startsWith("/v1/")) {
        await next();
        return undefined;
      }
      const waitS = addresses.take(clientAddress(c));
      if (waitS > 0) {
        return refuse(c, waitS, "address");
      }
      await next();
      return undefined;
    },
    signInWait: (c) => addresses.wait(clientAddress(c)),
    failedSignIn: (c) => {
      addresses.take(clientAddress(c));
    },
    lifter: (athleteId) => lifters.take(athleteId),
    refuse,
  };
}
