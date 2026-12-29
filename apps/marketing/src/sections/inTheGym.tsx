import type { ReactNode } from "react";
import { Phone } from "../parts/phone.tsx";
import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import { DoneSets, SetCard } from "../parts/setCard.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import plates from "../pictures/plates.webp";
import workout from "../pictures/workout.webp";
import styles from "./inTheGym.module.css";

const WARM_UPS = [
  { mark: "W", set: "45 × 10" },
  { mark: "W", set: "95 × 5" },
  { mark: "W", set: "135 × 3" },
  { mark: "1", set: "190 × 8", effort: "RPE 8" },
];

const SUPERSET = [{ mark: "1A", set: "360 × 12", effort: "RPE 8" }];

function Extra({
  title,
  more,
  children,
}: {
  readonly title: string;
  readonly more: string;
  readonly children: ReactNode;
}) {
  return (
    <li className={`${tile.tile} ${tile.gray} ${styles.extra}`}>
      <p className={text.runIn}>
        <b>{title}</b> {more}
      </p>
      {children}
    </li>
  );
}

export function InTheGym() {
  return (
    <Section topic="In the gym" title="One tap a set." rest="Then your phone goes back in your pocket.">
      <div className={`${tile.tile} ${tile.gray} ${styles.set}`}>
        <div className={styles.words}>
          <h3 className={styles.claim}>The weight and reps are already there. Tap the check.</h3>
          <p className={text.soft}>Rest starts by itself, and every set saves on your phone, signal or not.</p>
        </div>
        <div className={styles.scene}>
          <div className={styles.phone}>
            <Phone screen={workout} alt="" />
            <SetCard
              className={styles.card}
              name="Set 3 of 4"
              target="6–8, RPE 8"
              load="190"
              reps="6"
              plates="Each side of a 45 lb bar: 45 + 25 + 2.5"
            />
          </div>
        </div>
      </div>
      <ul className={`${tile.row} ${styles.extras}`}>
        <Extra title="Warm-ups, worked out." more="The right steps up to your first real set.">
          <div className={styles.sets}>
            <DoneSets sets={WARM_UPS} />
          </div>
        </Extra>
        <Extra title="Plates, not math." more="See what goes on each side of the bar.">
          <Picture src={plates} alt="" className={styles.plates} />
        </Extra>
        <Extra title="Every kind of set." more="Supersets, drop sets, timed holds and carries.">
          <div className={styles.sets}>
            <DoneSets sets={SUPERSET} />
            <SetCard name="Set 1B" target="10–12, RPE 8" load="90" reps="12" />
          </div>
        </Extra>
      </ul>
    </Section>
  );
}
