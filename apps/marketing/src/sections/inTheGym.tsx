import { Pins } from "../parts/pins.tsx";
import type { PinWeight } from "../parts/pins.tsx";
import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import { TapSet } from "../parts/tapSet.tsx";
import text from "../parts/text.module.css";
import gymScene from "../pictures/gymScene.webp";
import gymSceneNarrow from "../pictures/gymSceneNarrow.webp";
import pairScene from "../pictures/pairScene.webp";
import warmScene from "../pictures/warmScene.webp";
import styles from "./inTheGym.module.css";

const WARM_UPS: readonly PinWeight[] = [
  { name: "45 × 10", note: "Just the bar", plates: [] },
  { name: "95 × 5", note: "25 a side", plates: [25] },
  { name: "135 × 3", note: "45 a side", plates: [45] },
  { name: "190 × 6", note: "Set 1", plates: [45, 25, 2.5] },
];

const POINTS = [
  { point: "It’s already filled in", why: "The weight and reps are there before you lift." },
  { point: "Rest starts by itself", why: "Tap the check and the timer is running." },
  { point: "No signal, no problem", why: "Every set is saved on your phone first." },
] as const;

const WIDE = {
  width: 708,
  height: 400,
  ground: 324,
  start: 88,
  step: 177,
  plate: 141,
  post: 146,
  type: [0, 24, 16],
} as const;

const NARROW = {
  width: 350,
  height: 330,
  ground: 268,
  start: 44,
  step: 87,
  plate: 76,
  post: 99,
  type: [0, 16, 13],
} as const;

export function InTheGym() {
  return (
    <Section topic="In the gym" title="One tap a set." rest="Then your phone goes back in your pocket.">
      <Scene wide={gymScene} narrow={gymSceneNarrow} className={styles.scene}>
        <TapSet lift="Back Squat" className={styles.set} />
      </Scene>
      <ul className={styles.points}>
        {POINTS.map(({ point, why }) => (
          <li key={point}>
            <h3 className={text.heading}>{point}</h3>
            <p className={text.soft}>{why}</p>
          </li>
        ))}
      </ul>
      <div className={styles.more}>
        <Scene wide={warmScene} className={`${styles.tile} ${styles.warm}`}>
          <h3 className={styles.title}>Warm-ups, worked out</h3>
          <p className={styles.what}>The right steps up to your first real set.</p>
          <Pins pins={WARM_UPS} wide={WIDE} narrow={NARROW} />
        </Scene>
        <Scene wide={pairScene} className={`${styles.tile} ${styles.two}`}>
          <h3 className={styles.title}>Two lifts, no waiting</h3>
          <dl className={styles.pair}>
            <div>
              <dt>1A Leg Press</dt>
              <dd>360 × 12</dd>
            </div>
            <div>
              <dt>1B Lying Leg Curl</dt>
              <dd>90 × 12</dd>
            </div>
          </dl>
        </Scene>
      </div>
    </Section>
  );
}
