// The weight a friend's lift leads with. The cases are those of the phone's
// LiftGainTests, so a friend's list and the lifter's own read the same way.
import { expect, it } from "vitest";
import { friendWeight } from "../src/services/friendWeight.ts";

const TODAY = "2026-12-24";
const weigh = (days: [string, number][], sharesDays = true) =>
  friendWeight(
    days.map(([date, lb]) => ({ local_date: date, top_set: { load_lb: lb, reps: 5, rpe: null } })),
    TODAY,
    sharesDays,
  );
const october = (lb: number) => ({ load_lb: lb, since: "2026-10-01", whole_month: true });

it("counts from the end of the month two back, or one back for someone newer, else the first day", () => {
  const old = weigh([
    ["2026-09-01", 100],
    ["2026-10-28", 200],
    ["2026-12-21", 222],
  ]);
  expect(old).toEqual({ load_lb: 222, was: october(200) });
  const newer = weigh([
    ["2026-11-10", 200],
    ["2026-12-21", 222],
  ]);
  expect(newer?.was).toEqual({ load_lb: 200, since: "2026-11-01", whole_month: true });
  const first = weigh([
    ["2026-12-07", 200],
    ["2026-12-21", 210],
  ]);
  expect(first?.was).toEqual({ load_lb: 200, since: "2026-12-07", whole_month: false });
});

it("takes the best of the last three, leaves out a light day, and starts afresh after a break", () => {
  const easy = weigh([
    ["2026-10-28", 200],
    ["2026-12-07", 210],
    ["2026-12-14", 215],
    ["2026-12-21", 185],
  ]);
  expect(easy).toEqual({ load_lb: 215, was: october(200) });
  const light = weigh([
    ["2026-12-14", 200],
    ["2026-12-21", 45],
  ]);
  expect(light).toEqual({ load_lb: 200, was: null });
  const back = weigh([
    ["2026-11-20", 225],
    ["2026-12-21", 185],
  ]);
  expect(back?.load_lb).toBe(185);
});

it("says only the weight with one workout, none for weeks, or days kept private", () => {
  expect(weigh([["2026-12-21", 200]])).toEqual({ load_lb: 200, was: null });
  const old: [string, number][] = [
    ["2026-10-20", 200],
    ["2026-11-05", 210],
  ];
  expect(weigh(old)).toEqual({ load_lb: 210, was: null });
  const lately: [string, number][] = [
    ["2026-10-28", 200],
    ["2026-12-21", 222],
  ];
  expect(weigh(lately, false)).toEqual({ load_lb: 222, was: null });
});

it("has no weight for a lift done with none", () => {
  expect(weigh([])).toBeNull();
  expect(weigh([["2026-12-21", 0]])).toBeNull();
});
