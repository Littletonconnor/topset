import { AthleteID } from "@topset/schema/ids.ts";
import { Hono } from "hono";
import { expect, it } from "vitest";
import { silentLogger } from "../log.ts";
import { userCaller } from "../services/caller.ts";
import type { HttpEnv } from "./context.ts";
import { uploadLimit } from "./uploadLimit.ts";

const ANA = "ath_01M8QEDC000000000000000001";
const BEN = "ath_01M8QEDC000000000000000002";

/** An app that takes 100 bytes a day from each lifter, named by a header, at a time the test moves. */
function limited() {
  let at = new Date("2026-12-28T22:00:00Z");
  const app = new Hono<HttpEnv>();
  app.use(async (c, next) => {
    c.set("caller", userCaller(AthleteID.parse(c.req.header("x-lifter"))));
    await next();
  });
  app.use(uploadLimit(100, () => at, silentLogger));
  app.all("/", async (c) => c.json({ read: (await c.req.text()).length }));
  const send = async (lifter: string, bytes: number) =>
    app.request("/", {
      method: "PUT",
      headers: { "x-lifter": lifter, "content-length": String(bytes) },
      body: "x".repeat(bytes),
    });
  return {
    send,
    read: async (lifter: string) => app.request("/", { headers: { "x-lifter": lifter } }),
    sendUnsized: async (lifter: string, bytes: number) =>
      app.request("/", { method: "PUT", headers: { "x-lifter": lifter }, body: "x".repeat(bytes) }),
    tomorrow: () => {
      at = new Date("2026-12-29T00:00:00Z");
    },
  };
}

it("refuses what one lifter sends past the day's limit until the next day, and never a read or another lifter", async () => {
  const app = limited();
  expect((await app.send(ANA, 60)).status).toBe(200);
  const refused = await app.send(ANA, 60);
  expect(refused.status).toBe(429);
  expect(refused.headers.get("retry-after")).toBe("7200");
  expect((await app.send(ANA, 40)).status).toBe(200);
  expect((await app.read(ANA)).status).toBe(200);
  expect((await app.send(BEN, 60)).status).toBe(200);
  app.tomorrow();
  expect((await app.send(ANA, 60)).status).toBe(200);
});

it("counts a body that doesn't say its size by what arrived, and still hands it on", async () => {
  const app = limited();
  const first = await app.sendUnsized(ANA, 60);
  expect(await first.json()).toEqual({ read: 60 });
  expect((await app.sendUnsized(ANA, 60)).status).toBe(429);
});
