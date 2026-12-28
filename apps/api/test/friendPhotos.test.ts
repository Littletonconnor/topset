// Profile photos between friends: a friend sees one while its owner shows it,
// a stranger never does, and taking it back, unfriending, blocking or deleting
// the account hides it at once.
import { FriendPhotos } from "@topset/schema/friendPhotos.ts";
import { AthleteID } from "@topset/schema/ids.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { profilePhotos } from "../src/db/profilePhotos.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { isFailure } from "../src/services/failures.ts";
import { acceptFriendInvite, getFriendLink } from "../src/services/friendLinks.ts";
import { deletePhoto, friendPhoto, photoVersions, putPhoto } from "../src/services/friendPhotos.ts";
import { blockFriend } from "../src/services/friendBlocking.ts";
import { newId } from "../src/services/ids.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const deps = () => database.deps;

/** A JPEG as far as the server looks, different for each `fill`. */
const jpeg = (fill: number, size = 1000) =>
  Buffer.concat([Buffer.from("/9j/", "base64"), Buffer.alloc(size, fill)]).toString("base64");

async function lifter(name: string) {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

/** Ana and Ben, friends, with Ben showing a photo. */
async function pair() {
  const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
  const { code } = await getFriendLink(deps(), ben);
  await acceptFriendInvite(deps(), ana, code);
  await putPhoto(deps(), ben, { jpeg_base64: jpeg(1) });
  return { ana, ben };
}

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("a profile photo", () => {
  it("reaches friends, with a new version when it changes", async () => {
    const { ana, ben } = await pair();
    const before = FriendPhotos.parse(await photoVersions(deps(), ana));
    expect(before.mine).toBeNull();
    expect(before.friends.map((photo) => photo.athlete_id)).toEqual([ben.athleteId]);
    expect(await friendPhoto(deps(), ana, ben.athleteId)).toEqual({
      version: before.friends[0]?.version,
      jpeg_base64: jpeg(1),
    });
    await putPhoto(deps(), ben, { jpeg_base64: jpeg(2) });
    const after = await photoVersions(deps(), ana);
    expect(after.friends[0]?.version).not.toBe(before.friends[0]?.version);
    expect((await photoVersions(deps(), ben)).mine).toEqual(after.friends[0]);
  });

  it("is never shown to a stranger", async () => {
    const { ben } = await pair();
    const cal = await lifter("Cal");
    expect((await photoVersions(deps(), cal)).friends).toEqual([]);
    const asked = await friendPhoto(deps(), cal, ben.athleteId);
    expect(isFailure(asked) && asked.error.code).toBe("not_found");
  });

  it("goes when its owner takes it back, and when either side blocks", async () => {
    const [first, second] = [await pair(), await pair()];
    await deletePhoto(deps(), first.ben);
    expect((await photoVersions(deps(), first.ana)).friends).toEqual([]);
    await blockFriend(deps(), second.ana, second.ben.athleteId);
    expect((await photoVersions(deps(), second.ana)).friends).toEqual([]);
    expect(isFailure(await friendPhoto(deps(), second.ana, second.ben.athleteId))).toBe(true);
  });

  it("is deleted with the account", async () => {
    const { ben } = await pair();
    await deleteAccount(deps(), ben);
    expect(await deps().db.select().from(profilePhotos).where(eq(profilePhotos.athleteId, ben.athleteId))).toEqual([]);
  });

  it("is refused when it is no JPEG or too large", async () => {
    const ana = await lifter("Ana");
    const put = async (jpeg_base64: string) =>
      fetch(`${served.url}/v1/friends/photo`, {
        method: "PUT",
        headers: { authorization: `Bearer ${devToken(ana.athleteId)}`, "content-type": "application/json" },
        body: JSON.stringify({ jpeg_base64 }),
      });
    expect((await put(Buffer.from("<svg/>").toString("base64"))).status).toBe(400);
    expect((await put(jpeg(1, 300_000))).status).toBe(400);
    expect((await put(jpeg(1))).status).toBe(204);
  });
});
