import { inOrder } from "./inOrder.ts";
import styles from "./plateCalendar.module.css";

const WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
/** The days trained of a month that starts on a Tuesday. */
const TRAINED = [1, 3, 5, 8, 10, 12, 15, 17, 19, 22];
const TODAY = 24;
const DAYS = Array.from({ length: 31 }, (_, place) => place + 1);

function lookOf(day: number): string | undefined {
  if (day === TODAY) {
    return styles.today;
  }
  return TRAINED.includes(day) ? styles.plate : undefined;
}

/** A month with a plate for every day trained. */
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
