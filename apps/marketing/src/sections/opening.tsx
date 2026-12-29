import { EmailForm } from "../parts/emailForm.tsx";
import { Phone } from "../parts/phone.tsx";
import text from "../parts/text.module.css";
import today from "../pictures/today.avif";
import tug from "../pictures/tugPhone.avif";
import workout from "../pictures/workout.avif";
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
          The strength training log for iPhone. Pick a program, tap to log each set, and Topset works out your next
          weight.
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
          screen={tug}
          alt="A tug of war with Maya: you’re pulling ahead, 31 of 52 sets to 19 of 50"
          first
        />
      </div>
    </div>
  );
}
