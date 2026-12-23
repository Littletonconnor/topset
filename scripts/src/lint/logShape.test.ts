import { test } from "vitest";
import { logShape } from "./logShape.ts";
import { ruleTester } from "./ruleTester.ts";

const FILE = "apps/api/src/http/app.ts";
const PHRASE =
  'The message is a fixed lowercase phrase naming the event, such as "tool failed". Put values in the fields.';

test("log-shape accepts the valid cases and reports the invalid ones", () => {
  ruleTester.run("log-shape", logShape, {
    valid: [
      { code: 'logger.log("info", "request", { method: "GET", route: "/v1", status: 200, ms: 3 });', filename: FILE },
      { code: 'context.logger.log("error", "tool failed", { tool: "get_athlete", err });', filename: FILE },
      { code: 'logger.log("info", "stopping");', filename: "apps/api/src/main.ts" },
      { code: "logger.log(level, `x ${y}`, { athlete_id });", filename: "apps/api/test/serve.ts" },
      { code: 'addToEvent({ tool: "get_athlete", tool_outcome: "ok" });', filename: FILE },
      { code: 'addToEvent(ai ? { caller: "ai" } : { caller: "app" });', filename: FILE },
      { code: 'logger.log("info", "request", { status: 200, ...addedToEvent() });', filename: FILE },
      { code: "other.log(`x ${y}`);", filename: FILE },
    ],
    invalid: [
      {
        code: "addToEvent(ai ? { caller } : { email });",
        filename: FILE,
        errors: [
          {
            message:
              'Log attribute "email" names "email", which identifies the lifter or their training. Log the shape instead: a count, a duration, a status or a code-defined name.',
          },
        ],
      },
      {
        code: 'logger.log("info", `saved ${id}`);',
        filename: FILE,
        errors: [{ message: PHRASE }],
      },
      {
        code: 'logger.log("info", "Saved the Session.");',
        filename: FILE,
        errors: [{ message: PHRASE }],
      },
      {
        code: 'logger.log(level, "request");',
        filename: FILE,
        errors: [{ message: 'The level is a literal: "debug", "info", "warn" or "error".' }],
      },
      {
        code: 'logger.log("info", "request", { path: c.req.path, restSeconds: 90, ...extra });',
        filename: FILE,
        errors: [
          {
            message:
              'Log attribute "path" names "path", which identifies the lifter or their training. Log the shape instead: a count, a duration, a status or a code-defined name.',
          },
          { message: 'Log attribute "restSeconds" must be snake_case, with any unit in the key (rest_seconds, ms).' },
          { message: "Name each log field in the object literal: no spreads or computed keys." },
        ],
      },
      {
        code: 'logger.log("info", "request", fields);',
        filename: FILE,
        errors: [{ message: "Pass log fields as an object literal, so each key can be checked here." }],
      },
    ],
  });
});
