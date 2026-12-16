// Sign in with Apple's grant ends on Delete account: POST /v1/me/apple-revoke
// trades the phone's code for Apple's token and revokes it, a server without
// the Apple key answers 204 and says so, and Apple refusing answers 502.
import { generateKeyPairSync } from "node:crypto";
import { AthleteID } from "@topset/schema/ids.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Level } from "../src/log.ts";
import { appleClientSecret, appleRevoker } from "../src/services/appleSignIn.ts";
import type { AppleKey, AppleRevoker } from "../src/services/appleSignIn.ts";
import { devToken } from "../src/services/auth.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";

let database: TestDatabase;
const lifter = AthleteID.parse("ath_01JQ0000000000000000000A11");

const { privateKey, publicKey } = generateKeyPairSync("ec", { namedCurve: "P-256" });
const KEY: AppleKey = {
  teamId: "TEAM123456",
  keyId: "KEY1234567",
  privateKey: privateKey.export({ type: "pkcs8", format: "pem" }).toString(),
  clientId: "app.topset.Topset",
};
const NOW = new Date("2026-12-16T04:00:00Z");
const refuse = () => Promise.resolve(new Response(null, { status: 400 }));

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: lifter, name: "Apple" });
});

afterAll(async () => {
  await database.drop();
});

async function revoke(revokeApple: AppleRevoker | undefined, body: unknown) {
  const logs: { level: Level; msg: string }[] = [];
  const served = await serveApp(
    database.deps,
    {
      log: (level, msg) => {
        logs.push({ level, msg });
      },
    },
    revokeApple === undefined ? {} : { revokeApple },
  );
  const response = await fetch(`${served.url}/v1/me/apple-revoke`, {
    method: "POST",
    headers: { authorization: `Bearer ${devToken(lifter)}`, "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  await served.close();
  return { status: response.status, logs };
}

describe("appleClientSecret", () => {
  it("is an ES256 token Apple can check with the key's public half", async () => {
    const secret = await appleClientSecret(KEY, NOW);
    const [header, claims, signature] = secret.split(".");
    expect(JSON.parse(Buffer.from(header ?? "", "base64url").toString())).toEqual({ alg: "ES256", kid: KEY.keyId });
    expect(JSON.parse(Buffer.from(claims ?? "", "base64url").toString())).toEqual({
      iss: KEY.teamId,
      iat: 1_797_393_600,
      exp: 1_797_393_900,
      aud: "https://appleid.apple.com",
      sub: KEY.clientId,
    });
    const verifier = await crypto.subtle.importKey(
      "spki",
      publicKey.export({ type: "spki", format: "der" }),
      { name: "ECDSA", namedCurve: "P-256" },
      false,
      ["verify"],
    );
    const ok = await crypto.subtle.verify(
      { name: "ECDSA", hash: "SHA-256" },
      verifier,
      Buffer.from(signature ?? "", "base64url"),
      new TextEncoder().encode(`${header}.${claims}`),
    );
    expect(ok).toBe(true);
  });
});

describe("appleRevoker", () => {
  it("trades the code for a refresh token, then revokes that token", async () => {
    const calls: { url: string; form: URLSearchParams }[] = [];
    const send = (url: string, init: RequestInit) => {
      calls.push({ url, form: new URLSearchParams(typeof init.body === "string" ? init.body : "") });
      return Promise.resolve(
        url.endsWith("/token")
          ? Response.json({ refresh_token: "r.token", access_token: "a.token" })
          : new Response(null, { status: 200 }),
      );
    };
    await appleRevoker(KEY, () => NOW, send)("c0de");
    expect(calls.map((call) => call.url)).toEqual([
      "https://appleid.apple.com/auth/token",
      "https://appleid.apple.com/auth/revoke",
    ]);
    expect(calls[0]?.form.get("code")).toBe("c0de");
    expect(calls[1]?.form.get("token")).toBe("r.token");
    expect(calls[1]?.form.get("token_type_hint")).toBe("refresh_token");
  });

  it("throws when Apple refuses the code", async () => {
    await expect(appleRevoker(KEY, () => NOW, refuse)("old")).rejects.toThrow(/400/);
  });
});

describe("POST /v1/me/apple-revoke", () => {
  it("revokes with the code the phone sent", async () => {
    const codes: string[] = [];
    const record = (code: string) => {
      codes.push(code);
      return Promise.resolve();
    };
    const { status } = await revoke(record, { authorization_code: "c0de" });
    expect(status).toBe(204);
    expect(codes).toEqual(["c0de"]);
  });

  it("answers 204 and logs it when the server has no Apple key", async () => {
    const { status, logs } = await revoke(undefined, { authorization_code: "c0de" });
    expect(status).toBe(204);
    expect(logs).toContainEqual({ level: "warn", msg: "apple grant kept" });
  });

  it("answers 502 when Apple refuses, so the app deletes anyway", async () => {
    const { status, logs } = await revoke(() => Promise.reject(new Error("Apple answered 400")), {
      authorization_code: "c0de",
    });
    expect(status).toBe(502);
    expect(logs).toContainEqual({ level: "error", msg: "apple grant not revoked" });
  });

  it("refuses a body without a code", async () => {
    expect((await revoke(undefined, {})).status).toBe(400);
  });
});
