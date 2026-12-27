// Dealing from a pool in an order set by a string, so everyone in a challenge
// gets the same bingo card or the same deck from its id.

const seedOf = (text: string) =>
  text
    .split("")
    .reduce((hash, letter) => Math.imul(hash ^ (letter.codePointAt(0) ?? 0), 16_777_619) >>> 0, 2_166_136_261);
const nextOf = (seed: number) => (Math.imul(seed, 1_664_525) + 1_013_904_223) >>> 0;

/** The first `count` drawn from the pool, each once: the same ones for the same `from` every time. */
export function dealt<T>(pool: readonly T[], from: string, count: number): T[] {
  const left = [...pool];
  const drawn: T[] = [];
  let seed = seedOf(from);
  while (drawn.length < count && left.length > 0) {
    seed = nextOf(seed);
    // The high bits: the low ones of this generator repeat.
    drawn.push(...left.splice((seed >>> 8) % left.length, 1));
  }
  return drawn;
}
