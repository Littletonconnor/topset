// How the process itself is doing, every five minutes: memory, and how long
// its one thread was held up. When every route slows at once this line says
// whether the server was busy or was waiting for something else.
import { monitorEventLoopDelay } from "node:perf_hooks";
import type { Logger } from "./log.ts";
import { tenths } from "./requestEvent.ts";

const EVERY_MS = 300_000;
const MB = 1_048_576;
const NS_PER_MS = 1_000_000;

/** Starts the pulse. The timer never keeps the process alive; call the result to stop it. */
export function startPulse(logger: Logger, everyMs = EVERY_MS): () => void {
  const delay = monitorEventLoopDelay({ resolution: 20 });
  delay.enable();
  const timer = setInterval(() => {
    const { rss, heapUsed } = process.memoryUsage();
    logger.log("info", "process sampled", {
      rss_mb: Math.round(rss / MB),
      heap_mb: Math.round(heapUsed / MB),
      loop_p99_ms: tenths(delay.percentile(99) / NS_PER_MS),
      loop_max_ms: tenths(delay.max / NS_PER_MS),
      up_minutes: Math.round(process.uptime() / 60),
    });
    delay.reset();
  }, everyMs);
  timer.unref();
  return () => {
    clearInterval(timer);
    delay.disable();
  };
}
