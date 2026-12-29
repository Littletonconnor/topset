import { LoadedBar } from "../parts/loadedBar.tsx";
import { PinLight, Pins } from "../parts/pins.tsx";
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
  { name: "45 × 10", note: "Warm-up", plates: [] },
  { name: "95 × 5", note: "Warm-up", plates: [25] },
  { name: "135 × 3", note: "Warm-up", plates: [45] },
  { name: "190 × 6", note: "Set 1", plates: [45, 25, 2.5] },
];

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
        <LoadedBar plates={[45, 25, 2.5]} unit="lb" className={styles.bar} land={false} />
      </Scene>
      <TapSet className={styles.set} />
      <p className={`${text.lead} ${styles.lead}`}>
        The weight and reps are already there. Tap the check and rest starts by itself, signal or not.
      </p>
      <div className={styles.more}>
        <PinLight />
        <Scene wide={warmScene} className={styles.tile}>
          <h3 className={styles.title}>Warm-ups, worked out</h3>
          <p className={styles.what}>The right steps up to your first real set.</p>
          <Pins pins={WARM_UPS} wide={WIDE} narrow={NARROW} />
        </Scene>
        <Scene wide={pairScene} className={styles.tile}>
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
