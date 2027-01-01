import { levelRows } from "../parts/levels.ts";
import { liftPage } from "../parts/liftPages.ts";
import { LevelTable } from "../parts/levelTable.tsx";
import type { LevelRows } from "../parts/levelTable.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./standards.module.css";

const LIFTS = ["bench-press", "squat", "deadlift", "shoulder-press"].map(liftPage);

const rowsAt = (scale: "men" | "women", bodyweightLb: number): LevelRows =>
  levelRows(
    scale,
    `At ${bodyweightLb} lb`,
    LIFTS.map(({ exercise, short }) => ({ exercise, bodyweightLb, head: short })),
  );

/** The big lifts side by side, for someone of one weight. Each lift's own page has the other weights. */
export function StandardsForAll() {
  return (
    <Section title="How much should I lift?" rest="The most you could lift once, in pounds, at each level.">
      <LevelTable men={rowsAt("men", 180)} women={rowsAt("women", 140)} flush />
      <p className={`${text.soft} ${styles.note}`}>
        These are for lifters under 40. Each lift’s calculator has other body weights.
      </p>
    </Section>
  );
}
