import type { ReactNode } from "react";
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
  readonly className?: string | undefined;
  /** Makes the check a button. */
  readonly onLog?: () => void;
  /** What the card says under the set. */
  readonly children?: ReactNode;
}

/** The set the lifter is on, as the app draws it. It grows with the size of its text. */
export function SetCard({ name, target, load, reps, className = "", onLog, children }: SetCardProps) {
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
          {onLog === undefined ? (
            <span className={styles.log}>
              <Check />
            </span>
          ) : (
            <button type="button" className={styles.log} aria-label="Log the set" onClick={onLog}>
              <Check />
            </button>
          )}
        </div>
        {children}
      </div>
    </div>
  );
}
