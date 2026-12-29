// Which address a request is counted against when nobody is signed in.
// Cloudflare, in front of mcp.gettopset.app, names the caller in
// CF-Connecting-IP; Railway's edge names them in X-Real-IP.
import { isIPv6 } from "node:net";
import type { Context } from "hono";

const MAPPED_V4 = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/iu;

/** The first four groups of an IPv6 address, written out: 2001:db8::1 gives 2001:db8:0:0. */
function firstHalf(address: string): string {
  const [left = "", right] = address.toLowerCase().split("::");
  const before = left === "" ? [] : left.split(":");
  const after = right === undefined || right === "" ? [] : right.split(":");
  const gap = Array.from({ length: Math.max(0, 8 - before.length - after.length) }, () => "0");
  return [...before, ...gap, ...after]
    .slice(0, 4)
    .map((group) => group.replace(/^0+(?=.)/u, ""))
    .join(":");
}

/**
 * What one address counts as. A phone or a home is given a whole /64 of IPv6
 * addresses and moves about in it, so all of it is one caller.
 */
export function callerKey(address: string): string {
  const plain = address.trim();
  const mapped = MAPPED_V4.exec(plain)?.[1];
  if (mapped !== undefined) {
    return mapped;
  }
  return isIPv6(plain) ? `${firstHalf(plain)}::/64` : plain;
}

const keyOf = (header: string | undefined): string | undefined =>
  header === undefined ? undefined : callerKey(header);

/** The caller a request that is not signed in counts against. */
export function clientAddress(c: Context): string {
  return keyOf(c.req.header("cf-connecting-ip")) ?? keyOf(c.req.header("x-real-ip")) ?? "unknown";
}

/** Whether Cloudflare and Railway name the same caller, for the request line. Never the address. */
export function addressCheck(c: Context): "same" | "differ" | "one" | "none" {
  const cloudflare = keyOf(c.req.header("cf-connecting-ip"));
  const railway = keyOf(c.req.header("x-real-ip"));
  if (cloudflare === undefined || railway === undefined) {
    return cloudflare === railway ? "none" : "one";
  }
  return cloudflare === railway ? "same" : "differ";
}
