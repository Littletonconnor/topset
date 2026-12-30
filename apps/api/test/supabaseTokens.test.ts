// Checking Supabase tokens without the network: signature, issuer, expiry,
// key rotation, and the athlete id each Supabase user signs in as.
import { randomUUID } from "node:crypto";
import { describe, expect, it } from "vitest";
import { fakeIssuer, ISSUER } from "./supabaseIssuer.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { SupabaseUnreachable } from "../src/services/unreachable.ts";

describe("supabaseVerifier", () => {
  it("accepts a token Supabase signed, and reads the user, client and email", async () => {
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const sub = randomUUID();
    expect(await verify(await issuer.sign({ sub, email: "sam@example.com" }))).toEqual({
      sub,
      clientId: null,
      email: "sam@example.com",
    });
    expect((await verify(await issuer.sign({ sub, clientId: "client-1" })))?.clientId).toBe("client-1");
  });

  it("refuses an expired token, another issuer, another key and a tampered body", async () => {
    const issuer = await fakeIssuer();
    const other = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const sub = randomUUID();
    const good = await issuer.sign({ sub });
    const [head = "", , signature = ""] = good.split(".");
    const forged = Buffer.from(JSON.stringify({ iss: ISSUER, sub: randomUUID(), role: "authenticated", exp: 9e9 }));
    expect(await verify(await issuer.sign({ sub, expiresIn: -1 }))).toBeNull();
    expect(await verify(await issuer.sign({ sub, iss: "https://elsewhere.supabase.co/auth/v1" }))).toBeNull();
    expect(await verify(await other.sign({ sub }))).toBeNull();
    expect(await verify(`${head}.${forged.toString("base64url")}.${signature}`)).toBeNull();
    expect(await verify("not a token")).toBeNull();
  });
});

describe("a password sign-in", () => {
  it("is refused for a lifter, who signs in with an emailed code or Apple", async () => {
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const lifter = { sub: randomUUID(), email: "sam@example.com" };
    expect(await verify(await issuer.sign({ ...lifter, method: "password" }))).toBeNull();
    expect(await verify(await issuer.sign({ sub: lifter.sub, method: "password" }))).toBeNull();
    expect((await verify(await issuer.sign({ ...lifter, method: "otp" })))?.sub).toBe(lifter.sub);
    expect((await verify(await issuer.sign({ ...lifter, method: "oauth" })))?.sub).toBe(lifter.sub);
  });

  it("works for the two test accounts that have a password", async () => {
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const signedIn = await Promise.all(
      ["review@gettopset.app", "probe@gettopset.app"].map(async (email) =>
        verify(await issuer.sign({ sub: randomUUID(), email, method: "password" })),
      ),
    );
    expect(signedIn.map((claims) => claims?.email)).toEqual(["review@gettopset.app", "probe@gettopset.app"]);
  });
});

describe("supabaseVerifier's keys", () => {
  it("fetches the keys once, and again for an unknown key at most once a minute", async () => {
    const issuer = await fakeIssuer();
    let seconds = 1_000_000;
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys, now: () => seconds });
    const sub = randomUUID();
    await verify(await issuer.sign({ sub, expiresIn: 9e9 }));
    await verify(await issuer.sign({ sub, expiresIn: 9e9 }));
    expect(issuer.fetches()).toBe(1);
    await verify(await issuer.sign({ sub, kid: "rotated", expiresIn: 9e9 }));
    expect(issuer.fetches()).toBe(1);
    seconds += 60;
    await verify(await issuer.sign({ sub, kid: "rotated", expiresIn: 9e9 }));
    expect(issuer.fetches()).toBe(2);
  });

  it("accepts every token that arrives while the keys are first being fetched, with one fetch", async () => {
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const sub = randomUUID();
    const token = await issuer.sign({ sub });
    const claims = await Promise.all([verify(token), verify(token), verify(token), verify(token)]);
    expect(claims.map((claim) => claim?.sub)).toEqual([sub, sub, sub, sub]);
    expect(issuer.fetches()).toBe(1);
  });

  it("needs no fetch for the first token once the keys were fetched early", async () => {
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    await verify.fetchKeys();
    expect(issuer.fetches()).toBe(1);
    const sub = randomUUID();
    expect((await verify(await issuer.sign({ sub })))?.sub).toBe(sub);
    expect(issuer.fetches()).toBe(1);
  });

  it("fetches again for the first token when the early fetch failed", async () => {
    const issuer = await fakeIssuer();
    let down = true;
    const verify = supabaseVerifier({
      issuer: ISSUER,
      keys: () => (down ? Promise.reject(new Error("Supabase is down")) : issuer.keys()),
    });
    await verify.fetchKeys();
    down = false;
    const sub = randomUUID();
    expect((await verify(await issuer.sign({ sub })))?.sub).toBe(sub);
  });
});

describe("supabaseVerifier while Supabase is down", () => {
  it("can't say who a token is while the keys can't be fetched, and asks for them again five seconds later", async () => {
    const issuer = await fakeIssuer();
    let down = true;
    let seconds = 1_000_000;
    const verify = supabaseVerifier({
      issuer: ISSUER,
      keys: () => (down ? Promise.reject(new Error("Supabase is down")) : issuer.keys()),
      now: () => seconds,
    });
    const sub = randomUUID();
    const token = await issuer.sign({ sub, expiresIn: 9e9 });
    await expect(verify(token)).rejects.toThrow(SupabaseUnreachable);
    down = false;
    await expect(verify(token)).rejects.toThrow(SupabaseUnreachable);
    seconds += 5;
    expect((await verify(token))?.sub).toBe(sub);
  });

  it("goes on accepting tokens it knows the key of while Supabase is down", async () => {
    const issuer = await fakeIssuer();
    let down = false;
    let seconds = 1_000_000;
    const verify = supabaseVerifier({
      issuer: ISSUER,
      keys: () => (down ? Promise.reject(new Error("Supabase is down")) : issuer.keys()),
      now: () => seconds,
    });
    await verify.fetchKeys();
    down = true;
    seconds += 60;
    const sub = randomUUID();
    const rotated = await issuer.sign({ sub, kid: "rotated", expiresIn: 9e9 });
    await expect(verify(rotated)).rejects.toThrow(SupabaseUnreachable);
    expect((await verify(await issuer.sign({ sub, expiresIn: 9e9 })))?.sub).toBe(sub);
  });
});

describe("athleteIdForUser", () => {
  it("gives each Supabase user one fixed athlete id", () => {
    const sub = randomUUID();
    expect(athleteIdForUser(sub)).toBe(athleteIdForUser(sub));
    expect(athleteIdForUser(sub)).not.toBe(athleteIdForUser(randomUUID()));
    expect(athleteIdForUser("ffffffff-ffff-ffff-ffff-ffffffffffff")).toBe("ath_7ZZZZZZZZZZZZZZZZZZZZZZZZZ");
  });
});
