import { describe, expect, it } from "vitest";
import { parseEnv } from "./env.ts";

const DATABASE_URL = "postgres://topset:topset@localhost:5432/topset";

describe("parseEnv", () => {
  it("fills defaults around the one required value", () => {
    const env = parseEnv({ DATABASE_URL });
    expect(env).toEqual({
      NODE_ENV: "development",
      PORT: 8787,
      DATABASE_URL,
      DATABASE_POOL_MAX: 5,
      AUTH_MODE: "supabase",
    });
  });

  it("names a missing database URL", () => {
    expect(() => parseEnv({})).toThrow(/DATABASE_URL/);
  });

  it("refuses dev sign-in in production", () => {
    expect(() => parseEnv({ DATABASE_URL, NODE_ENV: "production", AUTH_MODE: "dev" })).toThrow(/AUTH_MODE=dev/);
  });
});
