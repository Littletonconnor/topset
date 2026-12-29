import { LEVELS, levelThresholds } from "@topset/training/liftLevel.ts";
import type { LiftPage } from "../parts/liftPages.ts";
import { LevelTable } from "../parts/levelTable.tsx";
import type { LevelRows } from "../parts/levelTable.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import { startingSentence } from "../parts/words.ts";
import styles from "./standards.module.css";

const WEIGHTS = { men: [140, 160, 180, 200, 220, 240], women: [100, 120, 140, 160, 180, 200] };

function rowsFor(exercise: string, scale: "men" | "women"): LevelRows {
  const weights = WEIGHTS[scale];
  const columns = weights.map((bodyweightLb) => {
    const lines = levelThresholds(exercise, { scale, bodyweightLb, age: null });
    if (lines === null) {
      throw new Error(`"${exercise}" has no strength levels, so liftWords.json can't ask about them.`);
    }
    return lines;
  });
  const rows = LEVELS.map((level, place) => ({
    level: startingSentence(level),
    maxes: columns.map((lines) => Math.round((lines[place] ?? 0) / 5) * 5),
  }));
  return { weights, rows };
}

/** The app's strength levels, for people wondering how much they should lift. */
export function Standards({ exercise, ask }: { readonly exercise: LiftPage["exercise"]; readonly ask: string }) {
  return (
    <Section tone="gray" topic={ask} title="See where you stand." rest="The most you could lift once, in pounds.">
      <LevelTable men={rowsFor(exercise, "men")} women={rowsFor(exercise, "women")} />
      <p className={`${text.soft} ${styles.note}`}>
        These are for lifters under 40. The numbers ease a little with each year after that.
      </p>
    </Section>
  );
}
