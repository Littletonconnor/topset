import { createHash } from "node:crypto";
import { describe, expect, it } from "vitest";
import { personCheckRoutes, TURNSTILE } from "./personCheck.ts";

const KEY = "1x00000000000000000000AA";

describe("the page that checks a person is asking for a code", () => {
  it("is not there until the check has a key", async () => {
    expect((await personCheckRoutes(undefined).request("/sign-in/check")).status).toBe(404);
  });

  it("runs its own script and Cloudflare's, and nothing else", async () => {
    const response = await personCheckRoutes(KEY).request("/sign-in/check");
    const page = await response.text();
    expect(page).toContain(KEY);
    const [, code = ""] = /<script>([\s\S]*?)<\/script>/.exec(page) ?? [];
    const hash = createHash("sha256").update(code).digest("base64");
    const policy = response.headers.get("content-security-policy") ?? "";
    expect(policy).toContain(`script-src 'sha256-${hash}' ${TURNSTILE}; frame-src ${TURNSTILE}`);
    expect(policy).toContain("default-src 'none'");
    expect(policy).not.toContain("connect-src");
  });
});
