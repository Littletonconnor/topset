import { EmailForm } from "../parts/emailForm.tsx";
import { Phone } from "../parts/phone.tsx";
import text from "../parts/text.module.css";
import bench from "../pictures/bench.webp";
import today from "../pictures/today.webp";
import workout from "../pictures/workout.webp";
import { TopBar } from "./topBar.tsx";
import styles from "./opening.module.css";

export function Opening() {
  return (
    <div className={styles.opening}>
      <TopBar />
      <div className={styles.words} id="notify">
        <h1 className={styles.title}>
          Log the set.
          <br />
          Know what’s next.
        </h1>
        <p className={`${text.lead} ${styles.lead}`}>
          The strength training log for iPhone. Log a set in one tap, and Topset works out the weight for your next one.
        </p>
        <EmailForm />
      </div>
      <div className={styles.phones}>
        <Phone
          className={`${styles.side} ${styles.left}`}
          screen={today}
          alt="Today: an upper-body workout with five lifts and their weights"
          first
        />
        <Phone
          className={styles.middle}
          screen={workout}
          alt="A bench press workout: set 3 filled in at 190 lb for 6 reps, a check to log it, and the rest counting down"
          first
        />
        <Phone
          className={`${styles.side} ${styles.right}`}
          screen={bench}
          alt="A year of bench press: 155 to 215 lb, a dot for every workout, and the next weight"
          first
        />
      </div>
    </div>
  );
}
