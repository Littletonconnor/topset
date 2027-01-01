import { LEVELS, levelThresholds } from "@topset/training/liftLevel.ts";
import type { LevelRows } from "./levelTable.tsx";
import { startingSentence } from "./words.ts";

type Scale = "men" | "women";

/** One lift for a lifter of one body weight. */
interface Column {
  readonly exercise: string;
  readonly bodyweightLb: number;
  readonly head: string | number;
}

/** The most someone at each level could lift once, a column for each lift and body weight. */
export function levelRows(scale: Scale, corner: string, columns: readonly Column[]): LevelRows {
  const lines = columns.map(({ exercise, bodyweightLb }) => {
    const found = levelThresholds(exercise, { scale, bodyweightLb, age: null });
    if (found === null) {
      throw new Error(`"${exercise}" has no strength levels, so no page can ask about them.`);
    }
    return found;
  });
  const rows = LEVELS.map((level, place) => ({
    level: startingSentence(level),
    maxes: lines.map((line) => Math.round((line[place] ?? 0) / 5) * 5),
  }));
  return { corner, columns: columns.map(({ head }) => head), rows };
}
