import type { WeightUnit } from "@topset/training/units.ts";
import type { Drawing } from "./drawings.ts";
import { LoadedBar } from "./loadedBar.tsx";
import styles from "./nextPicture.module.css";
import type { NextWorkout } from "./nextWorkout.ts";
import { Picture } from "./picture.tsx";
import text from "./text.module.css";

/** Digits that fit beside the picture at full size: "190", not "127.5". */
const SHORT = 3;

function Weight({ weight, unit }: NextWorkout) {
  const long = String(weight).length > SHORT;
  return (
    <span className={`${styles.weight} ${long ? styles.long : ""}`}>
      {weight}
      <small> {unit}</small>
    </span>
  );
}

interface NextPictureProps {
  /** Null until what they typed makes sense. */
  readonly next: NextWorkout | null;
  readonly unit: WeightUnit;
  /** The lift itself, for one with no bar to load. */
  readonly scene: Drawing | null;
}

/** The next weight over the loaded bar, and why it's that. */
export function NextPicture({ next, unit, scene }: NextPictureProps) {
  return (
    <div className={styles.next}>
      <div className={styles.picture}>
        {scene === null ? (
          <LoadedBar plates={next?.plates ?? []} unit={unit} className={styles.bar} />
        ) : (
          <Picture src={scene} alt="" className={styles.scene} first />
        )}
        <output className={styles.answer}>
          <span className={text.heading}>Next time</span>
          {next !== null && <Weight {...next} />}
        </output>
      </div>
      <p className={styles.why}>{next?.why ?? "Put in the weight, and the reps you got on each set."}</p>
    </div>
  );
}
