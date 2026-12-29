import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./privacy.module.css";

const PROMISES = [
  { title: "Never sold", what: "Not your workouts, not your weight, not your email." },
  { title: "No ads", what: "Not in the app, and not aimed at you from it." },
  { title: "Yours to take", what: "Export every set as a spreadsheet, or delete it all." },
] as const;

export function Privacy() {
  return (
    <Section topic="Privacy" title="Your training is yours.">
      <ul className={styles.promises}>
        {PROMISES.map(({ title, what }) => (
          <li key={title}>
            <h3>{title}</h3>
            <p className={text.soft}>{what}</p>
          </li>
        ))}
      </ul>
    </Section>
  );
}
