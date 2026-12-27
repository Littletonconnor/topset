import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { keepConnections } from "./keepConnections.ts";
import type { Logger } from "./log.ts";

const lines: [string, string, object][] = [];
const logger: Logger = {
  log: (level, msg, fields = {}) => {
    lines.push([level, msg, fields]);
  },
};

describe("keeping connections open between requests", () => {
  beforeEach(() => {
    lines.length = 0;
    vi.useFakeTimers();
  });
  afterEach(() => {
    vi.useRealTimers();
  });

  it("touches the pool every minute and stays quiet while nothing closed", async () => {
    const touch = vi.fn<() => Promise<void>>().mockResolvedValue();
    const stop = keepConnections({ touch, closed: () => 0 }, logger);
    await vi.advanceTimersByTimeAsync(180_000);
    stop();
    await vi.advanceTimersByTimeAsync(180_000);
    expect(touch).toHaveBeenCalledTimes(3);
    expect(lines).toEqual([]);
  });

  it("says once how many had closed", async () => {
    let closed = 0;
    const stop = keepConnections(
      { touch: vi.fn<() => Promise<void>>().mockResolvedValue(), closed: () => closed },
      logger,
    );
    closed = 2;
    await vi.advanceTimersByTimeAsync(120_000);
    stop();
    expect(lines).toEqual([["info", "connections reopened", expect.objectContaining({ closed: 2 })]]);
  });

  it("tries again a minute after the database could not be reached", async () => {
    const touch = vi.fn<() => Promise<void>>().mockResolvedValue().mockRejectedValueOnce(new Error("no route"));
    const stop = keepConnections({ touch, closed: () => 0 }, logger);
    await vi.advanceTimersByTimeAsync(120_000);
    stop();
    expect(touch).toHaveBeenCalledTimes(2);
    expect(lines.map(([level, msg]) => [level, msg])).toEqual([["warn", "connections not kept"]]);
  });
});
