import styles from "./setCard.module.css";

function Check() {
  return (
    <svg className={styles.check} viewBox="0 0 24 24" aria-hidden="true">
      <path d="m5.5 12.8 4.3 4.3 8.7-10" />
    </svg>
  );
}

interface SetCardProps {
  readonly name: string;
  readonly target: string;
  readonly load: string;
  readonly reps: string;
  readonly plates?: string;
  readonly className?: string | undefined;
}

/** The set the lifter is on, as the app draws it. It grows with the size of its text. */
export function SetCard({ name, target, load, reps, plates, className = "" }: SetCardProps) {
  return (
    <div className={`${styles.card} ${className}`}>
      <div className={styles.inside}>
        <p className={styles.top}>
          <b>{name}</b>
          <span>{target}</span>
        </p>
        <div className={styles.row}>
          <dl className={styles.fields}>
            <div>
              <dt>lb</dt>
              <dd>{load}</dd>
            </div>
            <div>
              <dt>Reps</dt>
              <dd>{reps}</dd>
            </div>
            <div>
              <dt>RPE</dt>
              <dd>–</dd>
            </div>
          </dl>
          <span className={styles.log}>
            <Check />
          </span>
        </div>
        {plates !== undefined && <p className={styles.plates}>{plates}</p>}
      </div>
    </div>
  );
}

interface DoneSet {
  /** W for a warm-up, or the set's number. */
  readonly mark: string;
  readonly set: string;
  readonly effort?: string;
}

/** Sets already logged, a line each. */
export function DoneSets({ sets }: { readonly sets: readonly DoneSet[] }) {
  return (
    <ul className={styles.done}>
      {sets.map(({ mark, set, effort }) => (
        <li key={set}>
          <span className={mark === "W" ? styles.warmUp : styles.mark}>{mark}</span>
          <b>{set}</b>
          {effort}
          <Check />
        </li>
      ))}
    </ul>
  );
}
