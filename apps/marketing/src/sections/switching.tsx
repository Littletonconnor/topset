import { Phone } from "../parts/phone.tsx";
import section from "../parts/section.module.css";
import text from "../parts/text.module.css";
import importPick from "../pictures/importPick.webp";
import importReady from "../pictures/importReady.webp";
import styles from "./switching.module.css";

export function Switching() {
  return (
    <section className={`${section.section} ${section.gray} ${styles.switching}`}>
      <div className={section.inner}>
        <div className={styles.tile}>
          <div className={styles.words}>
            <p className={section.topic}>Switching apps</p>
            <h2 className={section.title}>Bring every workout with you.</h2>
            <p className={`${text.lead} ${styles.lead}`}>
              Share your file from Strong, Hevy, Fitbod or MacroFactor. Your bests and next weights start where you left
              off.
            </p>
          </div>
          <div className={styles.scene}>
            <Phone
              className={styles.pick}
              screen={importPick}
              alt="Which app do you use now? MacroFactor, Strong, Hevy, Fitbod or another app"
            />
            <Phone className={styles.ready} screen={importReady} alt="18 workouts ready, from MacroFactor" />
          </div>
        </div>
      </div>
    </section>
  );
}
