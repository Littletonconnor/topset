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

  it("stays bounded under a flood of new clients, forgetting the least recently seen", () => {
    const time = clock();
    const buckets = new Buckets(1, time.now);
    buckets.take("regular");
    for (let i = 0; i < 25_000; i += 1) {
      buckets.take(`made-up-${i}`);
      if (i % 1000 === 0) {
        buckets.take("regular");
      }
    }
    expect(buckets.size).toBeLessThanOrEqual(10_000);
    // Still tracked, because it kept calling: its empty bucket holds.
    expect(buckets.wait("regular")).toBeGreaterThan(0);
    // Long gone, so it starts a fresh minute.
    expect(buckets.wait("made-up-0")).toBe(0);
  });
});
