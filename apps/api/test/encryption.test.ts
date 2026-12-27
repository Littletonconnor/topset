import postgres from "postgres";
import { describe, expect, it } from "vitest";
import { encryption } from "../src/db/encryption.ts";

const POOLER = "postgres://postgres.ref:secret@aws-1-us-west-1.pooler.supabase.com:5432/postgres";

/** What postgres.js will do with an address, once our options are added. */
const sslOf = (url: string) => postgres(url, { ...encryption(url) }).options.ssl;

describe("encryption", () => {
  it("encrypts a connection to another machine", () => {
    expect(sslOf(POOLER)).toBe("require");
  });

  it.each(["disable", "allow", "prefer"])("encrypts even when the address says sslmode=%s", (mode) => {
    expect(sslOf(`${POOLER}?sslmode=${mode}`)).toBe("require");
  });

  it("keeps the stricter check an address asks for", () => {
    expect(sslOf(`${POOLER}?sslmode=verify-full`)).toBe("verify-full");
  });

  it.each(["localhost", "127.0.0.1", "[::1]"])("leaves a database on this machine alone: %s", (host) => {
    expect(sslOf(`postgres://topset:topset@${host}:5432/topset`)).toBe(false);
  });
});
