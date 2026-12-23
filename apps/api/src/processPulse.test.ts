import { expect, it } from "vitest";
import { startPulse } from "./processPulse.ts";

it("logs memory and how long the thread was held up", async () => {
  const line = await new Promise<unknown>((resolve) => {
    const stop = startPulse(
      {
        log: (level, msg, fields) => {
          stop();
          resolve({ level, msg, fields });
        },
      },
      30,
    );
    // The pulse never keeps the process alive, so the test does.
    setTimeout(() => undefined, 500);
  });
  expect(line).toMatchObject({ level: "info", msg: "process sampled" });
  expect(JSON.stringify(line)).toMatch(/"rss_mb":\d+.*"loop_max_ms":[\d.]+/);
});
