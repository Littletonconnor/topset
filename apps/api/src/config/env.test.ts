import { describe, expect, it } from "vitest";
import { parseEnv } from "./env.ts";

const DATABASE_URL = "postgres://topset:topset@localhost:5432/topset";
const SUPABASE = {
  SUPABASE_URL: "https://abcdefghijklmnopqrst.supabase.co",
  SUPABASE_PUBLISHABLE_KEY: "sb_publishable_test",
  PUBLIC_URL: "https://mcp.gettopset.app",
};

describe("parseEnv", () => {
  it("fills defaults around the database and Supabase values", () => {
    const env = parseEnv({ DATABASE_URL, ...SUPABASE });
    expect(env).toEqual({
      NODE_ENV: "development",
      APPLE_WEB_SIGN_IN: "off",
      PORT: 8787,
      DATABASE_URL,
      DATABASE_POOL_MAX: 5,
      AUTH_MODE: "supabase",
      DEVELOPER_ATHLETE_IDS: [],
      APPLE_CLIENT_ID: "app.topset.Topset",
      ...SUPABASE,
    });
  });

  it("reads the developers as a comma-separated list of athlete ids, and refuses anything else", () => {
    const ids = ["ath_01JQ0000000000000000000001", "ath_01JQ0000000000000000000002"];
    const env = parseEnv({ DATABASE_URL, AUTH_MODE: "dev", DEVELOPER_ATHLETE_IDS: ` ${ids[0]}, ${ids[1]} ` });
    expect(env.DEVELOPER_ATHLETE_IDS).toEqual(ids);
    expect(() => parseEnv({ DATABASE_URL, AUTH_MODE: "dev", DEVELOPER_ATHLETE_IDS: "connor@example.com" })).toThrow(
      /DEVELOPER_ATHLETE_IDS/,
    );
  });

  it("needs Supabase's address, its public key and the API's own address for Supabase sign-in", () => {
    expect(() => parseEnv({ DATABASE_URL })).toThrow(/SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY and PUBLIC_URL/);
    expect(() => parseEnv({ DATABASE_URL, ...SUPABASE, PUBLIC_URL: undefined })).toThrow(/PUBLIC_URL/);
  });

  it("needs none of them for dev sign-in", () => {
    expect(parseEnv({ DATABASE_URL, AUTH_MODE: "dev" }).AUTH_MODE).toBe("dev");
  });

  it("takes the Apple key whole or not at all", () => {
    const apple = {
      APPLE_TEAM_ID: "TEAM123456",
      APPLE_KEY_ID: "KEY1234567",
      APPLE_SIGN_IN_KEY: "-----BEGIN PRIVATE KEY-----x",
    };
    expect(parseEnv({ DATABASE_URL, AUTH_MODE: "dev", ...apple }).APPLE_KEY_ID).toBe("KEY1234567");
    expect(() => parseEnv({ DATABASE_URL, AUTH_MODE: "dev", ...apple, APPLE_KEY_ID: undefined })).toThrow(
      /go together/,
    );
  });

  it("names a missing database URL", () => {
    expect(() => parseEnv({})).toThrow(/DATABASE_URL/);
  });

  it("refuses dev sign-in in production", () => {
    expect(() => parseEnv({ DATABASE_URL, NODE_ENV: "production", AUTH_MODE: "dev" })).toThrow(/AUTH_MODE=dev/);
  });
});
