import type { ErrorEvent } from "@sentry/node";
import { describe, expect, it } from "vitest";
import { attributesOf, scrubEvent, scrubMessage, startCrashReporting } from "./crashReporting.ts";

describe("startCrashReporting", () => {
  it("starts nothing without a DSN", () => {
    expect(startCrashReporting({ dsn: undefined, environment: "test", release: undefined })).toBeNull();
  });
});

describe("scrubMessage", () => {
  it("drops the values a failed query carried", () => {
    const message = 'Failed query: insert into "topset"."sets" ("load") values ($1)\nparams: 225,8,ses_01';
    expect(scrubMessage(message)).toBe(
      'Failed query: insert into "topset"."sets" ("load") values ($1) params: [dropped]',
    );
  });

  it("leaves other messages as they are", () => {
    expect(scrubMessage("Cannot read properties of undefined (reading 'days')")).toBe(
      "Cannot read properties of undefined (reading 'days')",
    );
  });
});

describe("scrubEvent", () => {
  it("drops the request and the user, and scrubs every exception", () => {
    const event: ErrorEvent = {
      type: undefined,
      request: { url: "https://mcp.gettopset.app/v1/sessions/ses_01", method: "GET" },
      user: { id: "ath_01" },
      exception: { values: [{ type: "Error", value: "Failed query: select\nparams: 225" }, { type: "PostgresError" }] },
    };
    expect(scrubEvent(event)).toEqual({
      type: undefined,
      exception: {
        values: [{ type: "Error", value: "Failed query: select params: [dropped]" }, { type: "PostgresError" }],
      },
    });
  });
});

describe("attributesOf", () => {
  it("keeps scalars, names errors and drops everything else", () => {
    const fields = { route: "/v1/sessions/:id", status: 500, ok: false, err: new TypeError("x"), extra: { a: 1 } };
    expect(attributesOf(fields)).toEqual({ route: "/v1/sessions/:id", status: 500, ok: false, err_name: "TypeError" });
  });
});
