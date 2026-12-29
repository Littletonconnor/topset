import { Hono } from "hono";
import { expect, it, vi } from "vitest";
import type { Fields, Logger } from "../log.ts";
import { countQuery } from "../requestEvent.ts";
import type { HttpEnv } from "./context.ts";
import { SLOW_MS, requestLog, routeOf } from "./requestLog.ts";

it("names the endpoint that answers, even one that takes next, and never the middleware before it", async () => {
  const seen: string[] = [];
  const app = new Hono<HttpEnv>();
  app.use(async (c, next) => {
    await next();
    seen.push(routeOf(c));
  });
  app.get("/things/all", async (c, next) => {
    await next();
    return c.text("all");
  });
  app.get("/things/:id", (c) => c.text("one"));
  await app.request("/things/all");
  await app.request("/things/7");
  expect(seen).toEqual(["/things/all", "/things/:id"]);
});

it("raises a slow request with what the database took and how long the server had been up", async () => {
  const slow: Fields[] = [];
  const logger: Logger = {
    log: (_level, msg, fields = {}) => {
      if (msg === "request slow") {
        slow.push(fields);
      }
    },
  };
  const clock = vi.spyOn(performance, "now");
  const app = new Hono<HttpEnv>();
  app.use(requestLog(logger));
  app.get("/things/:id", (c) => {
    countQuery(SLOW_MS - 100);
    clock.mockReturnValue(SLOW_MS + 200);
    return c.text("one");
  });
  clock.mockReturnValue(0);
  await app.request("/things/7");
  clock.mockRestore();
  expect(slow).toHaveLength(1);
  expect(slow[0]).toMatchObject({ route: "/things/:id", status: 200, ms: SLOW_MS + 200, db_queries: 1, db_ms: 900 });
  expect(slow[0]?.uptime_s).toEqual(expect.any(Number));
});
