// Where a Wilks score stands among raw powerlifters of the same sex and age
// group. The table is each lifter's best raw full-power (squat, bench press,
// deadlift) meet total since 2015 from OpenPowerlifting's public-domain data
// (12 Dec 2026), scored with the original Wilks formula. Age groups follow the
// meet age classes, by the age reached this calendar year.
import type { WilksScale } from "./wilks.ts";

export type WilksAgeGroup = "14-18" | "19-23" | "24-39" | "40-49" | "50-59" | "60-69" | "70+";

/** The percentiles each row of the table gives the score at. */
export const WILKS_PERCENTILES = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 99];

interface Field {
  /** Lifters in the group. */
  lifters: number;
  /** The score at each of `WILKS_PERCENTILES`. */
  scores: readonly number[];
}

/** The youngest age in each group, oldest group first. */
const GROUP_STARTS: readonly (readonly [number, WilksAgeGroup])[] = [
  [70, "70+"],
  [60, "60-69"],
  [50, "50-59"],
  [40, "40-49"],
  [24, "24-39"],
  [19, "19-23"],
  [14, "14-18"],
];

const FIELDS: Record<WilksScale, Record<WilksAgeGroup | "all", Field>> = {
  men: {
    "14-18": {
      lifters: 53_744,
      scores: [
        173, 218, 242.8, 259.5, 272.8, 284.3, 294.2, 302.6, 310.9, 318.2, 325.9, 333, 340.3, 347.8, 355.6, 364.5, 373.9,
        385.2, 398.5, 419.3, 457.5,
      ],
    },
    "19-23": {
      lifters: 77_611,
      scores: [
        230.8, 276.6, 298.2, 311.9, 322.9, 331.7, 339.7, 347.1, 354.2, 361.1, 367.8, 374.5, 381.3, 388.5, 396.1, 404.3,
        413.4, 424.2, 437.7, 458.6, 498.6,
      ],
    },
    "24-39": {
      lifters: 95_549,
      scores: [
        223.9, 273.3, 296.4, 311.4, 323.1, 332.9, 341.7, 349.7, 357.4, 365, 372.4, 379.7, 387.5, 395.6, 404, 413, 423.3,
        435.3, 451.1, 474.1, 517.5,
      ],
    },
    "40-49": {
      lifters: 15_982,
      scores: [
        193.6, 245.8, 269.1, 285, 297.2, 306.9, 315.5, 324.2, 332.4, 340.3, 347.6, 355.2, 362.4, 369.9, 378.2, 387.1,
        397.2, 408.3, 422.7, 445.3, 489.7,
      ],
    },
    "50-59": {
      lifters: 7715,
      scores: [
        180.1, 221.5, 241.6, 258.9, 272, 281.8, 289.9, 298.2, 306.2, 312.8, 319.1, 326.4, 334.1, 341.8, 349.3, 357,
        366.3, 377.3, 391, 409, 443.6,
      ],
    },
    "60-69": {
      lifters: 3711,
      scores: [
        148.6, 188.5, 207, 221.6, 232.5, 242.7, 252.3, 260.1, 268.2, 275.3, 283.5, 290.5, 298.5, 306.3, 314.3, 322.7,
        331.3, 343, 354.2, 372.9, 409.1,
      ],
    },
    "70+": {
      lifters: 1312,
      scores: [
        116.7, 150.2, 168.4, 180.2, 191.5, 198.9, 206.9, 214.2, 222.8, 229.5, 236.3, 244.3, 251.9, 260.3, 267.3, 276.6,
        284.5, 296, 307, 322.9, 350.4,
      ],
    },
    all: {
      lifters: 220_879,
      scores: [
        192.4, 245.3, 272.8, 290.3, 303.5, 314.4, 323.9, 332.7, 340.8, 348.7, 356.3, 364, 371.9, 379.9, 388.5, 397.7,
        408, 419.9, 435, 458.4, 502.6,
      ],
    },
  },
  women: {
    "14-18": {
      lifters: 17_520,
      scores: [
        150.5, 189.6, 211.8, 226.7, 238.1, 248.1, 257.6, 265.9, 273.4, 281.1, 288.7, 296.9, 304.2, 312.7, 322, 332.4,
        343.3, 356.2, 372.9, 398.7, 447.4,
      ],
    },
    "19-23": {
      lifters: 29_370,
      scores: [
        184.3, 227.6, 250.4, 265.3, 277.6, 287.8, 297, 305.2, 313.3, 321.3, 329.4, 337.5, 345.4, 353.9, 362.9, 372.6,
        383.9, 397.5, 414.7, 441.3, 490.3,
      ],
    },
    "24-39": {
      lifters: 53_434,
      scores: [
        185.8, 222.9, 243.5, 258, 269.7, 279.9, 289, 297.4, 306.2, 314.2, 322.6, 331, 339.4, 348.3, 358, 368.6, 380.8,
        395.6, 414.4, 444.4, 505.5,
      ],
    },
    "40-49": {
      lifters: 12_127,
      scores: [
        166.6, 201, 221, 235, 246.2, 256.1, 264.8, 272.9, 280.9, 289, 297, 305.4, 314.2, 323.2, 332.5, 343.3, 355.8,
        369.2, 388.3, 415.9, 477.1,
      ],
    },
    "50-59": {
      lifters: 4983,
      scores: [
        149.4, 183.7, 201.3, 213.5, 224.7, 234.2, 242.5, 251.4, 259.2, 266.7, 274.9, 282.8, 290.9, 300.5, 308.6, 318.6,
        329.3, 342.9, 359.6, 386.3, 445.5,
      ],
    },
    "60-69": {
      lifters: 1851,
      scores: [
        121.3, 156.8, 176.6, 188.1, 198.4, 206.1, 214.6, 223.5, 230.6, 238.4, 245, 251.9, 261.5, 269, 277.8, 288.6,
        299.7, 312.4, 327.5, 350.8, 406.8,
      ],
    },
    "70+": {
      lifters: 452,
      scores: [
        110.8, 138.1, 155.1, 165, 173.6, 179, 186, 192.5, 200, 206.9, 213, 219.7, 227.5, 234.6, 243.3, 252.4, 264.9,
        279, 295.4, 311.9, 377.4,
      ],
    },
    all: {
      lifters: 105_847,
      scores: [
        166.8, 207.3, 230, 245, 257.5, 268.1, 277.6, 286.6, 295.2, 303.6, 311.9, 320.5, 329.4, 338.5, 348.2, 358.9,
        370.8, 385.3, 404.1, 432.9, 490.3,
      ],
    },
  },
};

export interface WilksStanding {
  /** Whole percent of the field this score beats, 0 to 99. */
  percent: number;
  /** The age group compared with; null compares with every age. */
  group: WilksAgeGroup | null;
  /** The middle lifter's score in that field. */
  median: number;
  /** The score that starts the top 10%. */
  top10: number;
  lifters: number;
}

/** The meet age group for an age this year, or null under 14. */
export function wilksAgeGroup(age: number): WilksAgeGroup | null {
  return GROUP_STARTS.find(([start]) => age >= start)?.[1] ?? null;
}

/** The share of the field below a score, read along the table between its percentiles. */
function percentBelow(score: number, scores: readonly number[]): number {
  const above = scores.findIndex((at) => at > score);
  if (above === 0) {
    return 0;
  }
  if (above < 0) {
    return 99;
  }
  const low = scores[above - 1] ?? 0;
  const high = scores[above] ?? low;
  const from = WILKS_PERCENTILES[above - 1] ?? 0;
  const to = WILKS_PERCENTILES[above] ?? from;
  return Math.floor(from + ((to - from) * (score - low)) / (high - low));
}

/** Where a score stands among lifters of this scale, in the age group when the age is known. */
export function wilksStanding(score: number, scale: WilksScale, age: number | null): WilksStanding {
  const group = age === null ? null : wilksAgeGroup(age);
  const field = FIELDS[scale][group ?? "all"];
  return {
    percent: percentBelow(score, field.scores),
    group,
    median: field.scores[WILKS_PERCENTILES.indexOf(50)] ?? 0,
    top10: field.scores[WILKS_PERCENTILES.indexOf(90)] ?? 0,
    lifters: field.lifters,
  };
}
