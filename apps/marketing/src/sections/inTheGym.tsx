import type { StaticImageData } from "next/image";
import { Phone } from "../parts/phone.tsx";
import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import plates from "../pictures/plates.webp";
import setCard from "../pictures/setCard.webp";
import superset from "../pictures/superset.webp";
import warmUps from "../pictures/warmUps.webp";
import workout from "../pictures/workout.webp";
import styles from "./inTheGym.module.css";

interface Extra {
  readonly title: string;
  readonly more: string;
  readonly picture: StaticImageData;
  /** Fills the bottom of its tile, edge to edge. */
  readonly fills?: boolean;
}

const EXTRAS: readonly Extra[] = [
  { title: "Warm-ups, worked out.", more: "The right steps up to your first real set.", picture: warmUps },
  { title: "Plates, not math.", more: "See what goes on each side of the bar.", picture: plates, fills: true },
  { title: "Every kind of set.", more: "Supersets, drop sets, timed holds and carries.", picture: superset },
];

export function InTheGym() {
  return (
    <Section topic="In the gym" title="One tap a set." rest="Then your phone goes back in your pocket.">
      <div className={`${tile.tile} ${tile.gray} ${styles.set}`}>
        <div className={styles.words}>
          <h3 className={styles.claim}>The weight and reps are already there. Tap the check.</h3>
          <p className={text.soft}>Rest starts by itself, and every set saves on your phone, signal or not.</p>
        </div>
        <div className={styles.scene}>
          <Phone className={styles.phone} screen={workout} alt="" />
          <Picture className={styles.card} src={setCard} alt="Set 3 of 4: 190 lb, 6 reps, and the check that logs it" />
        </div>
      </div>
      <ul className={`${tile.row} ${styles.extras}`}>
        {EXTRAS.map(({ title, more, picture, fills }) => (
          <li key={title} className={`${tile.tile} ${tile.gray} ${styles.extra}`}>
            <p className={text.runIn}>
              <b>{title}</b> {more}
            </p>
            <Picture src={picture} alt="" className={fills === true ? styles.filling : styles.inset} />
          </li>
        ))}
      </ul>
    </Section>
  );
}
