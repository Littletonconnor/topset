import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import { TapSet } from "../parts/tapSet.tsx";
import text from "../parts/text.module.css";
import gymScene from "../pictures/gymScene.avif";
import gymSceneNarrow from "../pictures/gymSceneNarrow.avif";
import styles from "./inTheGym.module.css";

const POINTS = [
  { point: "It’s already filled in", why: "The weight and reps are there before you lift." },
  { point: "Rest starts by itself", why: "Tap the check and the timer is running." },
  { point: "No signal, no problem", why: "Every set is saved on your phone first." },
] as const;

export function InTheGym() {
  return (
    <Section topic="In the gym" title="Log a set in one tap." rest="Then put your phone down.">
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
    </Section>
  );
}
