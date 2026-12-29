// Links as Messages sees them: each shows the picture its sender's phone drew,
// a workout link opens the workout as it was sent, and both stop with the link,
// the workout or the account.
import { AthleteID, SessionID } from "@topset/schema/ids.ts";
import { eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { sessions } from "../src/db/sessions.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { deleteAccount } from "../src/services/deleteAccount.ts";
import { getFriendLink, replaceFriendLink } from "../src/services/friendLinks.ts";
import { leaveProgramFriends, putProgramLink } from "../src/services/friendPrograms.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";
import { jpegOf, lowerDay } from "./sharedLinkSpecs.ts";

let database: TestDatabase;
let served: Served;
const deps = () => database.deps;

async function lifter(name: string): Promise<Caller> {
  const id = newId("ath", AthleteID);
  await seedWeek3(database.deps, { id, name });
  return userCaller(id);
}

const put = async (caller: Caller, path: string, body: object): Promise<number> => {
  const answer = await fetch(`${served.url}/v1/links/${path}`, {
    method: "PUT",
    headers: { authorization: `Bearer ${devToken(caller.athleteId)}`, "content-type": "application/json" },
    body: JSON.stringify(body),
  });
  return answer.status;
};

const open = async (path: string) => fetch(`${served.url}${path}`);

/** The picture a page names for Messages. */
async function pictureOf(path: string): Promise<{ type: string | null; bytes: string }> {
  const html = await (await open(path)).text();
  const [, image = ""] = /og:image" content="https:\/\/mcp\.gettopset\.app([^"]+)"/.exec(html) ?? [];
  const picture = await open(image);
  return {
    type: picture.headers.get("content-type"),
    bytes: Buffer.from(await picture.arrayBuffer()).toString("base64"),
  };
}

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("a link's picture", () => {
  it("shows on the friend link in place of Topset's own, until the link is replaced", async () => {
    const ana = await lifter("Ana");
    const { code } = await getFriendLink(deps(), ana);
    expect((await pictureOf(`/f/${code}`)).type).toBe("image/png");
    expect(await put(ana, `${code}/picture`, { jpeg_base64: jpegOf(2) })).toBe(204);
    expect(await pictureOf(`/f/${code}`)).toEqual({ type: "image/jpeg", bytes: jpegOf(2) });
    await replaceFriendLink(deps(), ana);
    expect((await open(`/images/links/${code}`)).status).toBe(404);
  });

  it("shows on a program link, and goes when the lifter stops training it together", async () => {
    const ana = await lifter("Ana");
    const programId = (await getActiveProgram(deps(), ana))?.program.id;
    if (programId === undefined) {
      throw new Error("week3 seeds an active program");
    }
    await putProgramLink(deps(), ana, { programId, code: "PR0GRAM001" });
    expect(await put(ana, "PR0GRAM001/picture", { jpeg_base64: jpegOf(3) })).toBe(204);
    expect((await pictureOf("/p/PR0GRAM001")).bytes).toBe(jpegOf(3));
    await leaveProgramFriends(deps(), ana, programId);
    expect((await open("/images/links/PR0GRAM001")).status).toBe(404);
  });

  it("is set only by the link's owner, and only as a JPEG", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    const { code } = await getFriendLink(deps(), ana);
    expect(await put(ben, `${code}/picture`, { jpeg_base64: jpegOf(4) })).toBe(404);
    expect(await put(ana, `${code}/picture`, { jpeg_base64: Buffer.from("<svg/>").toString("base64") })).toBe(400);
    expect(await put(ana, "short/picture", { jpeg_base64: jpegOf(4) })).toBe(404);
    expect((await open(`/images/links/${code}`)).status).toBe(404);
  });
});

describe("a workout link", () => {
  it("opens the workout as it was sent, with the sender's first name", async () => {
    const ana = await lifter("ana <Lee>");
    expect(await put(ana, "W0RK0VT001/workout", lowerDay({ name: "Lower & core" }))).toBe(204);
    const html = await (await open("/w/w0rk0vt001")).text();
    expect(html).toContain("<h1>Ana finished Lower &amp; core</h1>");
    expect(html).toContain('og:description" content="9 sets, 1 PR"');
    expect(html).toContain("<li>Back Squat<i>PR</i><span>255 lb × 6</span></li>");
    expect(html).toContain("<li>Leg Press<span>370 lb × 12</span></li>");
    expect(html).not.toContain("Lee");
    expect((await pictureOf("/w/W0RK0VT001")).bytes).toBe(jpegOf(1));
  });

  it("names a PR's lift, and says no weight when the lifter hid it", async () => {
    const ana = await lifter("Ana");
    const best = { kind: "best" as const, detail: null, lines: [] };
    await put(ana, "BEST000001/workout", lowerDay({ ...best, name: "Back Squat" }));
    await put(ana, "BEST000002/workout", lowerDay({ ...best, name: "Overhead Press", detail: "135 lb × 5" }));
    const hidden = await (await open("/w/BEST000001")).text();
    expect(hidden).toContain('<h1>Ana hit a Back Squat PR</h1><div class="scan">');
    expect(await (await open("/w/BEST000002")).text()).toContain(
      "<h1>Ana hit an Overhead Press PR</h1><p>135 lb × 5</p>",
    );
  });

  it("waits a moment for a workout still on its way up", async () => {
    const ana = await lifter("Ana");
    const page = open("/w/S00N000001");
    await put(ana, "S00N000001/workout", lowerDay());
    expect((await page).status).toBe(200);
  });

  it("stops when the workout is deleted, and when the account is", async () => {
    const ana = await lifter("Ana");
    const [workout] = await deps().db.select().from(sessions).where(eq(sessions.athleteId, ana.athleteId));
    const sessionId = SessionID.parse(workout?.id);
    await put(ana, "G0NE000001/workout", lowerDay({ session_id: sessionId }));
    await put(ana, "G0NE000002/workout", lowerDay());
    expect((await open("/w/G0NE000001")).status).toBe(200);
    await deps().db.update(sessions).set({ deletedAt: deps().now() }).where(eq(sessions.athleteId, ana.athleteId));
    expect((await open("/w/G0NE000001")).status).toBe(404);
    expect((await open("/w/G0NE000002")).status).toBe(200);
    await deleteAccount(deps(), ana);
    expect((await open("/images/links/G0NE000002")).status).toBe(404);
  });
});

describe("a workout link sent twice", () => {
  it("can't be taken over by another lifter", async () => {
    const [ana, ben] = [await lifter("Ana"), await lifter("Ben")];
    await put(ana, "M1NE000001/workout", lowerDay());
    expect(await put(ben, "M1NE000001/workout", lowerDay({ name: "Upper" }))).toBe(409);
    expect(await (await open("/w/M1NE000001")).text()).toContain("Ana finished Lower");
    const { code } = await getFriendLink(deps(), ana);
    await put(ana, `${code}/picture`, { jpeg_base64: jpegOf(2) });
    expect(await put(ben, `${code}/workout`, lowerDay())).toBe(409);
    expect((await pictureOf(`/f/${code}`)).bytes).toBe(jpegOf(2));
  });

  it("sent again with weights hidden, loses them from its page and its picture", async () => {
    const ana = await lifter("Ana");
    await put(ana, "AGA1N00001/workout", lowerDay());
    const lines = [{ name: "Back Squat", figure: "3 sets", best: true }];
    expect(await put(ana, "AGA1N00001/workout", lowerDay({ lines, jpeg_base64: jpegOf(5) }))).toBe(204);
    const html = await (await open("/w/AGA1N00001")).text();
    expect(html).toContain("<span>3 sets</span>");
    expect(html).not.toContain("255 lb");
    expect((await pictureOf("/w/AGA1N00001")).bytes).toBe(jpegOf(5));
  });
});
