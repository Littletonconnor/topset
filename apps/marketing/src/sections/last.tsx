import { EmailForm } from "../parts/emailForm.tsx";
import { Phone } from "../parts/phone.tsx";
import finished from "../pictures/finished.webp";
import styles from "./last.module.css";

export function Last() {
  return (
    <section className={styles.last} id="join">
      <h2 className={styles.title}>Know your next set before you get there.</h2>
      <EmailForm onBlue />
      <div className={styles.scene}>
        <Phone
          className={styles.phone}
          screen={finished}
          alt="Workout complete: four of four this week, and a new best squat"
        />
      </div>
    </section>
  );
}
