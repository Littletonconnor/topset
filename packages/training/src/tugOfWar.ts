// Tug of war, for a workouts challenge with several friends: two sides, split
// in the order people joined so they stay even, each pulling with the average
// of its people's points. A side of three is no stronger than a side of two.

/** Who is on which side, 0 or 1, for people in the order they joined. */
export const tugSide = (place: number): 0 | 1 => (place % 2 === 0 ? 0 : 1);

/** A side's pull: the average of its people's points; 0 with nobody on it. */
export function tugPull(scores: readonly { side: number | null; score: number }[], side: 0 | 1): number {
  const own = scores.filter((each) => each.side === side);
  return own.length === 0 ? 0 : own.reduce((sum, each) => sum + each.score, 0) / own.length;
}
