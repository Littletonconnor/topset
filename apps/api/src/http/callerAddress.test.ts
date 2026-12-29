import { Hono } from "hono";
import { describe, expect, it } from "vitest";
import { addressCheck, callerKey, clientAddress } from "./callerAddress.ts";

describe("callerKey", () => {
  it("keeps an IPv4 address as it is, also when written as IPv6", () => {
    expect(callerKey("203.0.113.1")).toBe("203.0.113.1");
    expect(callerKey("::ffff:203.0.113.1")).toBe("203.0.113.1");
  });

  it("counts every address in one /64 as one caller, however it is written", () => {
    const home = callerKey("2001:db8:1:2:aaaa::1");
    expect(callerKey("2001:0DB8:0001:0002:bbbb:0:0:9")).toBe(home);
    expect(callerKey("2001:db8:1:3::1")).not.toBe(home);
    expect(callerKey("2001:db8::1")).toBe("2001:db8:0:0::/64");
    expect(callerKey("::1")).toBe("0:0:0:0::/64");
  });

  it("leaves anything that is not an address alone", () => {
    expect(callerKey("unknown")).toBe("unknown");
  });
});

/** What the server makes of a request with these headers. */
async function seen(headers: Record<string, string>) {
  const app = new Hono().get("/", (c) => c.json({ address: clientAddress(c), check: addressCheck(c) }));
  return (await app.request("/", { headers })).json();
}

describe("the caller's address", () => {
  it("is the one Railway names", async () => {
    const railway = { "x-real-ip": "203.0.113.1" };
    expect(await seen(railway)).toMatchObject({ address: "203.0.113.1" });
    expect(await seen({ ...railway, "cf-connecting-ip": "203.0.113.2" })).toMatchObject({ address: "203.0.113.1" });
    expect(await seen({ "cf-connecting-ip": "203.0.113.2" })).toMatchObject({ address: "unknown" });
  });

  it("says whether Cloudflare and Railway name the same caller", async () => {
    const cloudflare = { "cf-connecting-ip": "2001:db8:1:2::1" };
    expect(await seen({ ...cloudflare, "x-real-ip": "2001:db8:1:2:0:0:0:1" })).toMatchObject({ check: "same" });
    expect(await seen({ ...cloudflare, "x-real-ip": "203.0.113.1" })).toMatchObject({ check: "differ" });
    expect(await seen(cloudflare)).toMatchObject({ check: "one" });
    expect(await seen({})).toEqual({ address: "unknown", check: "none" });
  });
});
