import { expect, it } from "vitest";
import { placesOf, winnersOf } from "../src/automaticStandings.ts";

const did = (rank: number) => ({ trained: true, rank });
const away = { trained: false, rank: 0 };

it("shares a place between those level, and leaves out whoever didn't train", () => {
  expect(placesOf([did(5), away, did(9), did(5), did(0)])).toEqual([2, null, 1, 2, 4]);
});

it("lets everyone level at the top win together", () => {
  expect(winnersOf([did(9), did(9), did(2), away])).toEqual([true, true, false, false]);
});

it("has no result with one person training, or with nothing done that counts", () => {
  expect(winnersOf([did(9), away])).toBeNull();
  expect(winnersOf([did(0), did(0)])).toBeNull();
});
