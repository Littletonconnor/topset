// DELETE /v1/me over HTTP with Supabase sign-in: the lifter's token deletes,
// an AI's is refused, a Supabase failure answers 502 so the app sends it
// again, and a server without the secret key says it kept the sign-in.
import { randomUUID } from "node:crypto";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { Level } from "../src/log.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import type { SignInRemover } from "../src/services/deleteAccount.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import { fakeIssuer, ISSUER } from "./supabaseIssuer.ts";
import type { FakeIssuer } from "./supabaseIssuer.ts";

let database: TestDatabase;
let issuer: FakeIssuer;

beforeAll(async () => {
  database = await createTestDatabase();
  issuer = await fakeIssuer();
});

afterAll(async () => {
  await database.drop();
});

/** Serves the app with Supabase sign-in, seeds a new lifter, and sends DELETE /v1/me as them or as an AI. */
async function deleteMe(options: { removeSignIn?: SignInRemover; asAi?: boolean }) {
  const user = randomUUID();
  await seedWeek3(database.deps, { id: athleteIdForUser(user), name: "Deleted" });
  const logs: { level: Level; msg: string }[] = [];
  const served = await serveApp(
    database.deps,
    {
      log: (level, msg) => {
        logs.push({ level, msg });
      },
    },
    {
      signIn: { mode: "supabase", verify: supabaseVerifier({ issuer: ISSUER, keys: issuer.keys }) },
      ...(options.removeSignIn === undefined ? {} : { removeSignIn: options.removeSignIn }),
    },
  );
  const token = await issuer.sign(options.asAi === true ? { sub: user, clientId: "client_ai" } : { sub: user });
  const response = await fetch(`${served.url}/v1/me`, {
    method: "DELETE",
    headers: { authorization: `Bearer ${token}` },
  });
  await served.close();
  return { status: response.status, logs, user };
}

describe("DELETE /v1/me", () => {
  it("removes the lifter's sign-in", async () => {
    const removed: string[] = [];
    const { status, user } = await deleteMe({
      removeSignIn: (userId) => {
        removed.push(userId);
        return Promise.resolve();
      },
    });
    expect(status).toBe(204);
    expect(removed).toEqual([user]);
  });

  it("answers 502 when Supabase refuses, so the app sends it again", async () => {
    const { status, logs } = await deleteMe({ removeSignIn: () => Promise.reject(new Error("answered 500")) });
    expect(status).toBe(502);
    expect(logs).toContainEqual({ level: "error", msg: "sign-in not removed" });
  });

  it("logs a warning when the server has no secret key to remove the sign-in", async () => {
    const { status, logs } = await deleteMe({});
    expect(status).toBe(204);
    expect(logs).toContainEqual({ level: "warn", msg: "sign-in kept" });
  });

  it("refuses an AI's token", async () => {
    const { status } = await deleteMe({ asAi: true });
    expect([401, 403]).toContain(status);
  });
});
