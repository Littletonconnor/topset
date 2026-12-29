import { inOrder } from "./inOrder.ts";
import styles from "./plateCalendar.module.css";

const WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
/** The days trained of a month that starts on a Tuesday. */
const TRAINED = [1, 3, 5, 8, 10, 12, 15, 17, 19, 22];
/** The ones with a new best, in gold. */
const BESTS = new Set([5, 10, 17, 22]);
const TODAY = 24;
const DAYS = Array.from({ length: 31 }, (_, place) => place + 1);

function lookOf(day: number): string | undefined {
  if (day === TODAY) {
    return styles.today;
  }
  if (!TRAINED.includes(day)) {
    return undefined;
  }
  return BESTS.has(day) ? `${styles.plate} ${styles.best}` : styles.plate;
}

/** A month as the app's Calendar draws it: a plate for every day trained. */
export function PlateCalendar() {
  return (
    <div className={styles.month} aria-hidden>
      {WEEKDAYS.map((day) => (
        <b key={day}>{day[0]}</b>
      ))}
      {DAYS.map((day) => (
        <span key={day} className={lookOf(day)} style={inOrder(Math.max(TRAINED.indexOf(day), 0))}>
          {day}
        </span>
      ))}
    </div>
  );
}
