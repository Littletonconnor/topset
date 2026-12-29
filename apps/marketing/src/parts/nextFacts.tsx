import type { Range } from "@topset/training/types.ts";
import styles from "./nextFacts.module.css";
import type { LiftKit, NextWorkout } from "./nextWorkout.ts";
import text from "./text.module.css";

function Fact({ name, children }: { readonly name: string; readonly children: string }) {
  return (
    <div>
      <dt className={text.soft}>{name}</dt>
      <dd>{children}</dd>
    </div>
  );
}

const platesText = (plates: readonly number[], barbell: boolean): string =>
  plates.length === 0 ? (barbell ? "Just the bar" : "No plates") : plates.join(" + ");

interface NextFactsProps {
  readonly next: NextWorkout | null;
  readonly kit: LiftKit;
  readonly aim: Range;
}

/** What to load, how to warm up, and the most they could lift once. */
export function NextFacts({ next, kit, aim }: NextFactsProps) {
  const barbell = kit.loading === "barbell";
  const warmUps = next?.warmUps.map(({ weight, reps }) => `${weight} × ${reps}`).join(", ") ?? "";
  const nothing = next === null ? "–" : null;
  return (
    <dl className={styles.facts}>
      {kit.loading === "dumbbell" ? (
        <Fact name="Aim for">{`3 sets of ${aim.min} to ${aim.max}`}</Fact>
      ) : (
        <Fact name={barbell ? "On each side of the bar" : "Plates on each side"}>
          {nothing ?? platesText(next?.plates ?? [], barbell)}
        </Fact>
      )}
      <Fact name="Warm up with">{nothing ?? (warmUps === "" ? "Nothing, it’s light" : warmUps)}</Fact>
      {kit.mechanic === "compound" && (
        <Fact name="Most you could lift once">
          {nothing ?? (typeof next?.max === "number" ? `About ${next.max} ${next.unit}` : "Do a set of 12 or fewer")}
        </Fact>
      )}
    </dl>
  );
}
