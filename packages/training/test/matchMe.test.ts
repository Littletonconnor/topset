import { describe, expect, test } from "vitest";
import { matchNow, matchTarget } from "../src/matchMe.ts";
import type { Play, Player } from "../src/matchMe.ts";

const day = (n: number, hour = 12) => `2026-12-${n}T${hour}:00:00.000Z`;
const player = (id: string, over: Partial<Player> = {}): Player => ({ id, joined_at: day(10), left_at: null, ...over });
const play = (by: string, kind: Play["kind"], at: string): Play => ({ by, kind, at });
const two = [player("ana"), player("ben")];

describe("a call's target", () => {
  test("is the same share of each person's own best", () => {
    expect(matchTarget("push-up", 20 / 25, 15)).toBe(12);
    expect(matchTarget("plank", 0.8, 58)).toBe(45);
    // Going past their best is the whole of it, not more.
    expect(matchTarget("push-up", 1.3, 15)).toBe(15);
    expect(matchTarget("push-up", 0.01, 5)).toBe(1);
  });
});

describe("a game of Match me", () => {
  test("waits for the first call, then for the answer, then passes the call on", () => {
    const start = matchNow(two, [], { from: day(14), now: day(15) });
    expect([start.caller, start.call, start.due_at]).toEqual(["ana", null, day(16)]);

    const called = [play("ana", "call", day(15))];
    const open = matchNow(two, called, { from: day(14), now: day(16) });
    expect([open.caller, open.call?.at, open.due_at, open.round]).toEqual(["ana", day(15), day(17), 1]);

    const matched = matchNow(two, [...called, play("ben", "match", day(16))], { from: day(14), now: day(17) });
    expect([matched.caller, matched.round, matched.call, matched.due_at]).toEqual(["ben", 2, null, day(18)]);
    expect([...matched.letters.values()]).toEqual([0, 0]);
  });

  test("gives a letter for taking one, for no answer and for no call", () => {
    const taken = [play("ana", "call", day(14)), play("ben", "letter", day(14, 15))];
    expect(matchNow(two, taken, { from: day(14), now: day(14, 16) }).letters.get("ben")).toBe(1);
    const silent = matchNow(two, taken.slice(0, 1), { from: day(14), now: day(17) });
    expect([silent.letters.get("ben"), silent.caller, silent.round]).toEqual([1, "ben", 2]);
    // Nobody calls for eight days: two each.
    const quiet = matchNow(two, [], { from: day(14), now: day(22, 13) });
    expect([...quiet.letters.values()]).toEqual([2, 2]);
  });

  test("goes on without someone out of it, and ends with one left", () => {
    const three = [...two, player("cy", { left_at: day(15) })];
    const quiet = matchNow(three, [], { from: day(14), now: day(31) });
    expect(quiet.letters.get("cy")).toBe(0);
    expect(quiet.over_at).toBe(day(28));
    expect(quiet.letters.get("ana")).toBe(4);
  });

  test("asks nothing of someone who joined after the call", () => {
    const three = [...two, player("cy", { joined_at: day(16) })];
    const plays = [play("ana", "call", day(15)), play("ben", "match", day(16, 13))];
    const state = matchNow(three, plays, { from: day(14), now: day(16, 14) });
    expect([state.caller, state.letters.get("cy")]).toEqual(["ben", 0]);
  });
});
