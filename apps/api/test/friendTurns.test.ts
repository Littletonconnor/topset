// The games between friends with turns: throwing the ball on, and calling and
// answering a set in Match me.
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { devToken } from "../src/services/auth.ts";
import { leaveChallenge } from "../src/services/friendChallengeAnswers.ts";
import { getChallenges } from "../src/services/friendChallengeReads.ts";
import { playChallenge } from "../src/services/friendGamePlay.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { AFTER, WEDNESDAY, at, game, lift, result, seen } from "./playedGame.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;

beforeAll(async () => {
  database = await createTestDatabase();
  served = await serveApp({ ...database.deps, now: () => new Date(WEDNESDAY) });
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

describe("pass the ball", () => {
  it("is thrown on after training, not straight back, and loses for whoever holds it", async () => {
    const { ana, ben, cy, id } = await game(database, "ball");
    const toBen = { kind: "throw", to: ben.athleteId } as const;
    expect((await seen(database, "2026-12-15T15:00:00Z", { who: ana, id })).ball?.can_throw).toBe(false);
    expect((await playChallenge(at(database, "2026-12-15T15:00:00Z"), ana, { id, play: toBen }))?.error.message).toBe(
      "Train first, then throw it.",
    );
    await lift(database, ana, "2026-12-15T16:00:00.000Z");
    expect(await playChallenge(at(database, "2026-12-15T18:00:00Z"), ana, { id, play: toBen })).toBeNull();
    // Sent again after a lost answer.
    expect(await playChallenge(at(database, "2026-12-15T18:01:00Z"), ana, { id, play: toBen })).toBeNull();

    await lift(database, ben, "2026-12-16T10:00:00.000Z");
    const { ball } = await seen(database, WEDNESDAY, { who: ben, id });
    expect([ball?.holder_id, ball?.from_id, ball?.can_throw]).toEqual([ben.athleteId, ana.athleteId, true]);
    expect(ball?.to_ids).toEqual([cy.athleteId]);
    const back = { kind: "throw", to: ana.athleteId } as const;
    expect((await playChallenge(at(database, WEDNESDAY), ben, { id, play: back }))?.error.code).toBe("not_allowed");
    expect((await result(database, { who: ana, id })).won).toEqual(["Ana Hart", "Cy Moss"]);
  });

  it("goes to one friend when two throws arrive at once", async () => {
    const { ana, ben, cy, id } = await game(database, "ball");
    await lift(database, ana, "2026-12-15T16:00:00.000Z");
    const throws = [ben, cy].map(async (friend, second) =>
      playChallenge(at(database, `2026-12-15T18:00:0${second}Z`), ana, {
        id,
        play: { kind: "throw", to: friend.athleteId },
      }),
    );
    const codes = (await Promise.all(throws)).map((failure) => failure?.error.code ?? "made");
    expect(codes.toSorted()).toEqual(["made", "not_allowed"]);
  });

  it("is played over the API by an app that knows it, and hidden from one that doesn't", async () => {
    const { ana, ben, id } = await game(database, "ball");
    await lift(database, ana, "2026-12-15T16:00:00.000Z");
    const signedIn = { authorization: `Bearer ${devToken(ana.athleteId)}`, "content-type": "application/json" };
    const url = `${served.url}/v1/friends/challenges`;
    const send = async (body: unknown) =>
      fetch(`${url}/${id}/play`, {
        method: "POST",
        headers: { ...signedIn, "X-Topset-Knows": "minutes,several,games" },
        body: JSON.stringify(body),
      });
    expect((await send({ kind: "throw" })).status).toBe(400);
    expect((await send({ kind: "throw", to: ben.athleteId })).status).toBe(200);
    const read = async (knows: string) =>
      (await fetch(url, { headers: { ...signedIn, "X-Topset-Knows": knows } })).text();
    expect(await read("minutes,several,games")).toContain(id);
    expect(await read("minutes,several")).not.toContain(id);
  });
});

describe("match me", () => {
  it("asks each for the same share of their best, and gives a letter to whoever takes it", async () => {
    const { ana, ben, cy, id } = await game(database, "match");
    const call = { kind: "call", round: 1, move: "push-up", amount: 12 } as const;
    expect((await playChallenge(at(database, "2026-12-15T15:00:00Z"), ben, { id, play: call }))?.error.code).toBe(
      "not_allowed",
    );
    expect(await playChallenge(at(database, "2026-12-15T15:00:00Z"), ana, { id, play: call })).toBeNull();
    const called = await seen(database, "2026-12-15T16:00:00Z", { who: ben, id });
    expect([called.match?.move, called.match?.amount, called.members.find((m) => m.me)?.target]).toEqual([
      "push-up",
      12,
      12,
    ]);
    const answer = (kind: "match" | "letter") => ({ id, play: { kind, round: 1 } });
    expect(await playChallenge(at(database, "2026-12-15T17:00:00Z"), ben, answer("match"))).toBeNull();
    expect(await playChallenge(at(database, "2026-12-15T18:00:00Z"), cy, answer("letter"))).toBeNull();
    // Both had answered, so the call moves on; sending the last answer again changes nothing.
    expect(await playChallenge(at(database, "2026-12-15T18:01:00Z"), cy, answer("letter"))).toBeNull();
    const next = await seen(database, "2026-12-15T19:00:00Z", { who: ana, id });
    expect([next.match?.round, next.match?.caller_id, next.match?.move]).toEqual([2, ben.athleteId, null]);
    expect(next.members.map((m) => m.letters)).toEqual([0, 0, 1]);
  });

  it("ends for the last one left in when the others leave", async () => {
    const { ana, ben, cy, id } = await game(database, "match");
    expect(await leaveChallenge(at(database, "2026-12-15T15:00:00Z"), ben, id)).toBeNull();
    expect(await leaveChallenge(at(database, "2026-12-15T16:00:00Z"), cy, id)).toBeNull();
    expect((await getChallenges(at(database, AFTER), ana)).past.map((c) => c.challenge_id)).not.toContain(id);
  });
});
