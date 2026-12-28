// Lets the requests already in flight finish when the server is told to stop,
// so a deploy never cuts off a set being saved or an AI's answer.
import type { ServerType } from "@hono/node-server";

/**
 * Stops taking new connections and waits for every request already here to be
 * answered. True once all were; false when `maxMs` ran out first, and what was
 * left is cut off, because Railway ends the process soon after either way.
 */
export async function finishRequests(http: ServerType, maxMs: number): Promise<boolean> {
  return new Promise((resolve) => {
    const giveUp = setTimeout(() => {
      resolve(false);
      if ("closeAllConnections" in http) {
        http.closeAllConnections();
      }
    }, maxMs);
    http.close(() => {
      clearTimeout(giveUp);
      resolve(true);
    });
  });
}
