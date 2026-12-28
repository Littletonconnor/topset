// The Friends routes over HTTP: the lifter's own token reads the tab, a
// stranger's page is not found, and a friend link's page names its owner,
// escaped, while a dead link has no page.
import { randomUUID } from "node:crypto";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { athletes } from "../src/db/athletes.ts";
import { cheers } from "../src/db/friends.ts";
import { silentLogger } from "../src/log.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { acceptFriendInvite, getFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { friendsTab } from "../src/services/friendReads.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { newId } from "../src/services/ids.ts";
import { writeMeta } from "../src/services/rows.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { supabaseVerifier } from "../src/services/supabaseTokens.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { fakeIssuer, ISSUER } from "./supabaseIssuer.ts";

let database: TestDatabase;
let served: Served;
const deps = () => database.deps;

/** A fresh week3 lifter. Each test makes its own, because the suite runs tests in a shuffled order. */
async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("the routes", () => {
  it("answer the lifter and refuse a caller without a token", async () => {
    const [ana, cal] = [await lifter("Ana"), await lifter("Cal")];
    expect((await fetch(`${served.url}/v1/friends`)).status).toBe(401);
    const own = await fetch(`${served.url}/v1/friends`, {
      headers: { authorization: `Bearer ${devToken(ana.athleteId)}` },
    });
    expect(own.status).toBe(200);
    const stranger = await fetch(`${served.url}/v1/friends/${cal.athleteId}`, {
      headers: { authorization: `Bearer ${devToken(ana.athleteId)}` },
    });
    expect(stranger.status).toBe(404);
  });

  it("show a friend link's page with the owner's name, escaped, and no page for a dead link", async () => {
    const ben = await lifter("Ben");
    await deps().db.update(athletes).set({ displayName: `<b>Ben</b> "B" Lee` }).where(eq(athletes.id, ben.athleteId));
    const { code } = await getFriendLink(deps(), ben);
    const page = await fetch(`${served.url}/f/${code}`);
    expect(page.status).toBe(200);
    const html = await page.text();
    expect(html).toContain("<h1>Train with &lt;b&gt;Ben&lt;/b&gt; on Topset</h1>");
    expect(html).toContain(`href="topset://friends/${code}"`);
    expect(html).not.toContain("Lee");
    const [, image = ""] = /og:image" content="https:\/\/mcp\.gettopset\.app([^"]+)"/.exec(html) ?? [];
    const picture = await fetch(`${served.url}${image}`);
    expect([picture.status, picture.headers.get("content-type")]).toEqual([200, "image/png"]);
    expect((await fetch(`${served.url}/images/other.png`)).status).toBe(404);
    const expired = await fetch(`${served.url}/f/0000000000`);
    expect(expired.status).toBe(404);
    expect(await expired.text()).toContain("<h1>This friend link has expired</h1>");
    expect((await fetch(`${served.url}/f/not-a-code`)).status).toBe(404);
  });

  it("forget a deleted account: its friends no longer see it, nor its cheers", async () => {
    const [ben, cal] = [await lifter("Ben"), await lifter("Cal")];
    const { code } = await getFriendLink(deps(), cal);
    await acceptFriendInvite(deps(), ben, code);
    const [workout] = (await friendsTab(deps(), cal)).latest;
    if (workout === undefined) {
      throw new Error("Ben has a recent workout");
    }
    // A cheer from before they were taken out: nothing makes one now, but the rows leave with the account.
    const now = deps().now();
    await deps()
      .db.insert(cheers)
      .values({ ...writeMeta(cal, now), ownerId: ben.athleteId, sessionId: workout.session_id, cheeredAt: now });
    await deleteAccount(deps(), ben);
    expect((await friendsTab(deps(), cal)).people).toEqual([]);
    expect(await deps().db.select().from(cheers).where(eq(cheers.ownerId, ben.athleteId))).toEqual([]);
  });

  it("open a friend link typed in lower case, or with O for 0 and I or L for 1", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const { code } = await getFriendLink(deps(), ben);
    const retyped = code.toLowerCase().replaceAll("0", "o").replaceAll("1", "l");
    expect(await getFriendInvite(deps(), ana, retyped)).toMatchObject({ athlete_id: ben.athleteId });
    expect((await fetch(`${served.url}/f/${retyped}`)).status).toBe(200);
  });
});

describe("a cheer from an older app", () => {
  it("is answered as done, and nothing is kept", async () => {
    const [ben, cal] = [await lifter("Ben"), await lifter("Cal")];
    const { code } = await getFriendLink(deps(), cal);
    await acceptFriendInvite(deps(), ben, code);
    const [workout] = (await friendsTab(deps(), cal)).latest;
    if (workout === undefined) {
      throw new Error("Ben has a recent workout");
    }
    const url = `${served.url}/v1/friends/${ben.athleteId}/workouts/${workout.session_id}/cheer`;
    const headers = { authorization: `Bearer ${devToken(cal.athleteId)}` };
    expect((await fetch(url, { method: "PUT", headers })).status).toBe(204);
    expect((await friendsTab(deps(), cal)).latest[0]).toMatchObject({ cheered: false, cheered_by: [] });
  });
});

describe("the clubs an older app still reads", () => {
  it("are an empty list, so the rest of its friends reads go on", async () => {
    const ben = await lifter("Ben");
    const headers = { authorization: `Bearer ${devToken(ben.athleteId)}` };
    const answer = await fetch(`${served.url}/v1/friends/clubs`, { headers });
    expect(answer.status).toBe(200);
    expect(await answer.json()).toEqual({ clubs: [] });
  });
});

describe("a lifter who signed in but hasn't finished setup", () => {
  it("is told their profile is missing, never a 500", async () => {
    const ben = await lifter("Ben");
    const { code } = await getFriendLink(deps(), ben);
    // A real sign-in: the dev token only knows lifters who have a profile.
    const issuer = await fakeIssuer();
    const verify = supabaseVerifier({ issuer: ISSUER, keys: issuer.keys });
    const live = await serveApp(deps(), silentLogger, { signIn: { mode: "supabase", verify } });
    const headers = { authorization: `Bearer ${await issuer.sign({ sub: randomUUID() })}` };
    const link = await fetch(`${live.url}/v1/friends/link`, { headers });
    const replaced = await fetch(`${live.url}/v1/friends/link`, { method: "POST", headers });
    const accepted = await fetch(`${live.url}/v1/friends/invites/${code}`, { method: "POST", headers });
    await live.close();
    expect([link.status, replaced.status, accepted.status]).toEqual([404, 404, 404]);
    expect(await link.json()).toMatchObject({ error: "not_found" });
  });
});
