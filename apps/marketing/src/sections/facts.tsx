import styles from "./facts.module.css";

const FACTS = [
  { figure: "1,807", what: "exercises, each with a drawing" },
  { figure: "34", what: "ready-made programs" },
  { figure: "15", what: "challenges with friends" },
  { figure: "1 tap", what: "to log a set" },
] as const;

export function Facts() {
  return (
    <div className={styles.strip}>
      <ul className={styles.facts}>
        {FACTS.map(({ figure, what }) => (
          <li key={what}>
            <b>{figure}</b> {what}
          </li>
        ))}
      </ul>
    </div>
  );
}
