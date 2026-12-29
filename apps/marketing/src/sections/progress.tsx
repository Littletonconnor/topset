import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import { Picture } from "../parts/picture.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import strengthLevel from "../pictures/strengthLevel.avif";
import year from "../pictures/year.avif";
import yearNarrow from "../pictures/yearNarrow.webp";
import styles from "./progress.module.css";

const LIFTS = [
  { name: "Back Squat", gained: "20 lb", now: "285 lb" },
  { name: "Leg Press", gained: "20 lb", now: "370 lb" },
  { name: "Romanian Deadlift", gained: "15 lb", now: "235 lb" },
  { name: "Overhead Press", gained: "5 lb", now: "135 lb" },
] as const;

function Lifts() {
  return (
    <div className={`${tile.tile} ${tile.gray} ${styles.half}`}>
      <h3 className={text.heading}>Every lift, not just the big ones.</h3>
      <ul className={styles.lifts}>
        {LIFTS.map(({ name, gained, now }) => (
          <li key={name}>
            <p>
              <b>{name}</b>
              <span>
                <em>↑ {gained}</em> since October
              </span>
            </p>
            <b>{now}</b>
          </li>
        ))}
      </ul>
    </div>
  );
}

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
      <div className={styles.halves}>
        <Lifts />
        <div className={`${tile.tile} ${tile.gray} ${styles.level}`}>
          <div className={styles.half}>
            <h3 className={text.heading}>Know what your numbers mean.</h3>
            <p className={text.soft}>See your strength level on each lift, and how far the next one is.</p>
          </div>
          <Picture
            className={styles.rack}
            src={strengthLevel}
            alt="Overhead press on a rack: Intermediate at 142 lb, 32 lb to Advanced"
          />
        </div>
      </div>
    </Section>
  );
}
