import { describe, expect, it } from "vitest";
import { Buckets } from "./requestLimits.ts";

function clock(start = 0) {
  let at = start;
  return {
    now: () => at,
    advance: (ms: number) => {
      at += ms;
    },
  };
}

describe("Buckets", () => {
  it("lets a minute's requests through at once, then asks the next to wait", () => {
    const time = clock();
    const buckets = new Buckets(60, time.now);
    const waits = Array.from({ length: 60 }, () => buckets.take("a"));
    expect(waits.every((w) => w === 0)).toBe(true);
    expect(buckets.take("a")).toBe(1);
  });

  it("refills evenly over the minute", () => {
    const time = clock();
    const buckets = new Buckets(60, time.now);
    for (let i = 0; i < 60; i += 1) {
      buckets.take("a");
    }
    time.advance(1000);
    expect(buckets.take("a")).toBe(0);
    expect(buckets.take("a")).toBeGreaterThan(0);
    time.advance(60_000);
    expect(buckets.wait("a")).toBe(0);
  });

  it("keeps each client's count apart", () => {
    const time = clock();
    const buckets = new Buckets(2, time.now);
    buckets.take("a");
    buckets.take("a");
    expect(buckets.take("a")).toBeGreaterThan(0);
    expect(buckets.take("b")).toBe(0);
  });

  it("says how long to wait without spending a request", () => {
    const time = clock();
    const buckets = new Buckets(1, time.now);
    expect(buckets.wait("a")).toBe(0);
    expect(buckets.wait("a")).toBe(0);
    buckets.take("a");
    expect(buckets.wait("a")).toBe(60);
  });

  it("forgets full buckets once it tracks too many clients", () => {
    const time = clock();
    const buckets = new Buckets(10, time.now);
    for (let i = 0; i <= 10_000; i += 1) {
      buckets.take(`client-${i}`);
    }
    time.advance(60_000);
    buckets.take("late");
    expect(buckets.size).toBeLessThan(10);
  });
});
