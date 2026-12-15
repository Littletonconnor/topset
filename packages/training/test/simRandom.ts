// A seeded random source for the lifter simulation: the same seed gives the
// same year, so a nightly finding can be replayed by its seed.

export interface Random {
  /** Uniform in [0, 1). */
  readonly next: () => number;
  /** Uniform in [min, max). */
  readonly between: (min: number, max: number) => number;
  /** A whole number in [min, max]. */
  readonly int: (min: number, max: number) => number;
  /** True with probability p. */
  readonly chance: (p: number) => boolean;
  /** Normal with mean 0 and this standard deviation. */
  readonly normal: (sd: number) => number;
  readonly pick: <T>(items: readonly T[]) => T;
}

/** Mulberry32: small, fast and good enough for a simulation. */
export function seeded(seed: number): Random {
  let state = seed >>> 0;
  const next = (): number => {
    state = (state + 1_831_565_813) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4_294_967_296;
  };
  const random: Random = {
    next,
    between: (min, max) => min + (max - min) * next(),
    int: (min, max) => min + Math.floor(next() * (max - min + 1)),
    chance: (p) => next() < p,
    normal: (sd) => {
      const u = Math.max(next(), Number.EPSILON);
      return sd * Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * next());
    },
    pick: (items) => {
      const item = items[Math.floor(next() * items.length)];
      if (item === undefined) {
        throw new Error("pick from an empty list");
      }
      return item;
    },
  };
  return random;
}

/** A child seed, so each lifter's year does not depend on how many lifters ran before. */
export function childSeed(seed: number, index: number): number {
  return (Math.imul(seed ^ 2_654_435_769, 2_654_435_761) + Math.imul(index + 1, 40_503)) >>> 0;
}
