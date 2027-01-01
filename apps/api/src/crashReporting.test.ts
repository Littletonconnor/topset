import type { ErrorEvent } from "@sentry/node";
import { describe, expect, it } from "vitest";
import {
  attributesOf,
  causeCode,
  issueThrottle,
  keepBreadcrumb,
  scrubEvent,
  startCrashReporting,
} from "./crashReporting.ts";

describe("startCrashReporting", () => {
  it("starts nothing without a DSN", () => {
    expect(startCrashReporting({ dsn: undefined, environment: "test", release: undefined })).toBeNull();
  });
});

describe("keepBreadcrumb", () => {
  it("drops outgoing calls, whose address names the lifter's account", () => {
    expect(
      keepBreadcrumb({ category: "http", data: { url: "https://x.supabase.co/auth/v1/admin/users/1" } }),
    ).toBeNull();
    expect(keepBreadcrumb({ category: "console", message: "anything" })).toBeNull();
    expect(keepBreadcrumb({ category: "sync", message: "kept" })).toEqual({ category: "sync", message: "kept" });
  });
});

describe("issueThrottle", () => {
  it("lets each kind through its share an hour, then again the next hour", () => {
    let now = 0;
    const may = issueThrottle(() => now, 2);
    expect([may("a"), may("a"), may("a"), may("b")]).toEqual([true, true, false, true]);
    now = 3_600_000;
    expect(may("a")).toBe(true);
  });
});

describe("causeCode", () => {
  it("finds the database's code under the query error", () => {
    const cause = Object.assign(new Error("duplicate key"), { code: "23505" });
    expect(causeCode(new Error("Failed query", { cause }))).toBe("23505");
    expect(causeCode(new Error("plain"))).toBeNull();
  });
});

describe("scrubEvent", () => {
  it("drops the request and its path, keeps only the account id, and scrubs every exception", () => {
    const event: ErrorEvent = {
      type: undefined,
      request: { url: "https://mcp.gettopset.app/v1/sessions/ses_01", method: "GET" },
      transaction: "GET /p/abc123",
      tags: { route: "/p/:code" },
      user: { id: "ath_01", email: "a@b.co", ip_address: "203.0.113.2" },
      exception: { values: [{ type: "Error", value: "Failed query: select\nparams: 225" }, { type: "PostgresError" }] },
    };
    expect(scrubEvent(event)).toEqual({
      type: undefined,
      tags: { route: "/p/:code" },
      user: { id: "ath_01" },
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

  it("keeps the request's own reference and cuts any other id a string carries", () => {
    const ref = "3f1f9a52-8c1f-4b55-9f7c-2f5f0c7f1a11";
    expect(attributesOf({ request_ref: ref, reason: `user ${ref}` })).toEqual({
      request_ref: ref,
      reason: "user [uuid]",
    });
  });
});
