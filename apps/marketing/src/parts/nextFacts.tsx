import type { Range } from "@topset/training/types.ts";
import styles from "./nextFacts.module.css";
import type { LiftKit, NextWorkout } from "./nextWorkout.ts";
import text from "./text.module.css";

interface Fact {
  readonly name: string;
  readonly says: string;
}

function loadFact({ plates }: NextWorkout, { loading }: LiftKit, { min, max }: Range): Fact {
  if (loading === "dumbbell") {
    return { name: "Aim for", says: `3 sets of ${min} to ${max}` };
  }
  const barbell = loading === "barbell";
  const none = barbell ? "Just the bar" : "No plates";
  return {
    name: barbell ? "On each side of the bar" : "Plates on each side",
    says: plates.length === 0 ? none : plates.join(" + "),
  };
}

function warmUpFact({ warmUps }: NextWorkout): Fact {
  const sets = warmUps.map(({ weight, reps }) => `${weight} × ${reps}`).join(", ");
  return { name: "Warm up with", says: sets === "" ? "Nothing, it’s light" : sets };
}

const maxFact = ({ max, unit }: NextWorkout): Fact => ({
  name: "Most you could lift once",
  says: max === null ? "Do a set of 12 or fewer" : `About ${max} ${unit}`,
});

interface NextFactsProps {
  readonly next: NextWorkout;
  readonly kit: LiftKit;
  readonly aim: Range;
}

/** What to load, how to warm up, and the most they could lift once. */
export function NextFacts({ next, kit, aim }: NextFactsProps) {
  const facts = [loadFact(next, kit, aim), warmUpFact(next), ...(kit.mechanic === "compound" ? [maxFact(next)] : [])];
  return (
    <dl className={styles.facts}>
      {facts.map(({ name, says }) => (
        <div key={name}>
          <dt className={text.soft}>{name}</dt>
          <dd>{says}</dd>
        </div>
      ))}
    </dl>
  );
}
