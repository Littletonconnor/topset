import { Hono } from "hono";
import { expect, it } from "vitest";
import type { HttpEnv } from "./context.ts";
import { routeOf } from "./requestLog.ts";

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
