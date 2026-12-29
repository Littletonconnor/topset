import { exerciseOf, reasonFor } from "./catalog.ts";
import type { Day } from "./catalog.ts";
import { drawingOf, wideSceneOf } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./dayPhone.module.css";
import phone from "./phone.module.css";
import { setsText } from "./words.ts";

/** Seconds a set takes, and the rest after it on a big lift and a small one, as the app counts them. */
const SET = 45;
const REST = { compound: 150, isolation: 90 } as const;

/** About how long a workout takes, to the nearest 5 minutes. */
function minutes({ lifts }: Day): number {
  const seconds = lifts.reduce(
    (sum, { exercise, sets, rest }) => sum + sets * (SET + (rest ?? REST[exerciseOf(exercise).mechanic])),
    0,
  );
  return Math.max(5, Math.round(seconds / 300) * 5);
}

/** The lifts in sight before the page ends. */
const IN_SIGHT = 4;

/** An iPhone showing one workout of a program, as the app does. */
export function DayPhone({ day, weekday }: { readonly day: Day; readonly weekday: string }) {
  const [first] = day.lifts;
  const sets = day.lifts.reduce((sum, lift) => sum + lift.sets, 0);
  return (
    <figure className={phone.phone} aria-label={`${day.name} in Topset: its lifts, sets and reps`}>
      <div className={styles.screen} aria-hidden>
        <div className={styles.status}>
          <span>9:41</span>
          <span className={styles.island} />
          <svg className={styles.signs} viewBox="0 0 76 13">
            <path d="M0 9h3v4H0zM5 6h3v7H5zM10 3h3v10h-3zM15 0h3v13h-3z" />
            <path d="M25 5a10 10 0 0114 0M28 8a6 6 0 018 0M32 11v0" className={styles.waves} />
            <rect x="47.5" y="0.5" width="23" height="12" rx="3.800" className={styles.case} />
            <path d="M51 2h16a2 2 0 012 2v5a2 2 0 01-2 2H51a2 2 0 01-2-2V4a2 2 0 012-2zM72 4.500v4c2-.7 2-3.300 0-4z" />
          </svg>
        </div>
        <div className={styles.back}>
          <svg viewBox="0 0 24 24">
            <path d="M15 5l-7 7 7 7" />
          </svg>
        </div>
        <div className={styles.card}>
          {first !== undefined && <Picture src={wideSceneOf(first.exercise)} alt="" className={styles.scene} />}
          <p className={styles.title}>{day.name}</p>
          <p className={styles.about}>
            {weekday} · ~{minutes(day)} min
            <br />
            {day.lifts.length} exercises · {sets} sets
          </p>
        </div>
        <ul className={styles.lifts}>
          {day.lifts.slice(0, IN_SIGHT).map((lift) => (
            <li key={lift.exercise}>
              <Picture src={drawingOf(lift.exercise)} alt="" className={styles.drawing} />
              <div>
                <b>{exerciseOf(lift.exercise).name}</b>
                <span>{setsText(lift)}</span>
                <small>{reasonFor(lift.exercise)}</small>
              </div>
            </li>
          ))}
        </ul>
      </div>
    </figure>
  );
}
