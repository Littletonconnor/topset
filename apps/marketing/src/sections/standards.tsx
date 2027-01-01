import { levelRows } from "../parts/levels.ts";
import type { LiftPage } from "../parts/liftPages.ts";
import { LevelTable } from "../parts/levelTable.tsx";
import type { LevelRows } from "../parts/levelTable.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./standards.module.css";

const WEIGHTS = { men: [140, 160, 180, 200, 220, 240], women: [100, 120, 140, 160, 180, 200] };

const rowsFor = (exercise: string, scale: "men" | "women"): LevelRows =>
  levelRows(
    scale,
    "You weigh",
    WEIGHTS[scale].map((bodyweightLb) => ({ exercise, bodyweightLb, head: bodyweightLb })),
  );

/** The app's strength levels, for people wondering how much they should lift. */
export function Standards({ exercise, ask }: { readonly exercise: LiftPage["exercise"]; readonly ask: string }) {
  return (
    <Section tone="gray" title={ask} rest="The most you could lift once, in pounds, by what you weigh.">
      <LevelTable men={rowsFor(exercise, "men")} women={rowsFor(exercise, "women")} />
      <p className={`${text.soft} ${styles.note}`}>
        These are for lifters under 40. The numbers ease a little with each year after that.
      </p>
    </Section>
  );
}
