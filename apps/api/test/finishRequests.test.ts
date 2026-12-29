import { EventEmitter, once } from "node:events";
import { serve } from "@hono/node-server";
import { describe, expect, it } from "vitest";
import { finishRequests } from "../src/finishRequests.ts";

/** A server whose one answer waits until `answer` is called, and `asked` once someone wants it. */
async function slowServer() {
  const steps = new EventEmitter();
  const asked = once(steps, "asked");
  const answered = once(steps, "answer");
  const fetchSlowly = async () => {
    steps.emit("asked");
    await answered;
    return new Response("saved");
  };
  const http = serve({ fetch: fetchSlowly, port: 0, hostname: "127.0.0.1" });
  await once(http, "listening");
  const address = http.address();
  const port = typeof address === "object" ? address?.port : undefined;
  return { http, url: `http://127.0.0.1:${port}`, asked, answer: () => steps.emit("answer") };
}

describe("finishing requests", () => {
  it("answers the request already here before it says it is done", async () => {
    const { http, url, asked, answer } = await slowServer();
    const reply = fetch(url);
    await asked;
    const finished = finishRequests(http, 5000);
    await expect(fetch(url)).rejects.toThrow("fetch failed");
    answer();
    expect(await (await reply).text()).toBe("saved");
    expect(await finished).toBe(true);
  });

  it("gives up on a request that never ends", async () => {
    const { http, url, asked } = await slowServer();
    const cutOff = async () => {
      await asked;
      expect(await finishRequests(http, 20)).toBe(false);
    };
    await Promise.all([expect(fetch(url)).rejects.toThrow("fetch failed"), cutOff()]);
  });
});
