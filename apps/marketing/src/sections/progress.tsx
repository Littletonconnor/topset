import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import year from "../pictures/year.avif";
import yearNarrow from "../pictures/yearNarrow.webp";
import styles from "./progress.module.css";

export function Progress() {
  return (
    <Section topic="Getting stronger" title="Watch every lift go up." rest="A year of bench press, in plates.">
      <Scene wide={year} narrow={yearNarrow} className={styles.year}>
        <div className={styles.words}>
          <h3>Barbell Bench Press</h3>
          <p className={styles.now}>
            215 <small>lb</small>
          </p>
          <p>
            Up 60 lb since January. <span>Gold is what you added.</span>
          </p>
        </div>
        <p className={styles.months} aria-hidden>
          <span>Jan</span>
          <span>Dec</span>
        </p>
      </Scene>
    </Section>
  );
}
