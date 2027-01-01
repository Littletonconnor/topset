import { Picture } from "../parts/picture.tsx";
import { Pins } from "../parts/pins.tsx";
import type { PinWeight } from "../parts/pins.tsx";
import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import tabs from "../parts/tabs.module.css";
import text from "../parts/text.module.css";
import liftBench from "../pictures/liftBench.webp";
import liftDeadlift from "../pictures/liftDeadlift.avif";
import liftRow from "../pictures/liftRow.webp";
import nextScene from "../pictures/nextScene.webp";
import nextSceneNarrow from "../pictures/nextSceneNarrow.webp";
import styles from "./nextWeight.module.css";

const BENCH: readonly PinWeight[] = [
  { name: "Last time", weight: "190", plates: [45, 25, 2.5] },
  { name: "Today", weight: "195", plates: [45, 25, 5], look: "now" },
  { name: "Next", weight: "200", plates: [45, 25, 5, 2.5], look: "next" },
];

const ROW: readonly PinWeight[] = [
  { name: "Last time", weight: "155", plates: [45, 10] },
  { name: "Today", weight: "155", plates: [45, 10], look: "now" },
  { name: "Next", weight: "160", plates: [45, 10, 2.5], look: "next" },
];

const DEADLIFT: readonly PinWeight[] = [
  { name: "Before", plates: [] },
  { name: "Today", weight: "225", plates: [45, 45], look: "now" },
];

const REASONS = [
  {
    when: "You hit every rep",
    answer: "The weight goes up.",
    lift: "Barbell Bench Press",
    weight: "195 lb",
    why: "You got 8, 8 and 8 at 190, so it goes up.",
    lifter: liftBench,
    pins: BENCH,
  },
  {
    when: "You’re close",
    answer: "It stays until you get there.",
    lift: "Barbell Row",
    weight: "155 lb",
    why: "You got 10, 9 and 8. One more rep and it goes up.",
    lifter: liftRow,
    pins: ROW,
  },
  {
    when: "It’s a new lift",
    answer: "The lifts you know set the start.",
    lift: "Deadlift",
    weight: "225 lb",
    why: "It’s your first one, so your squat sets the start.",
    lifter: liftDeadlift,
    pins: DEADLIFT,
  },
] as const;

const WIDE = {
  width: 1200,
  height: 600,
  ground: 524,
  start: 462,
  step: 178,
  plate: 142,
  post: 250,
  type: [34, 20, 0],
} as const;

const NARROW = {
  width: 350,
  height: 560,
  ground: 494,
  start: 63,
  step: 112,
  plate: 92,
  post: 185,
  type: [23, 16, 0],
} as const;

export function NextWeight() {
  return (
    <Section
      id="how"
      title="It tells you what to lift next."
      rest="Topset works out the weight from your last sets, and says why."
      more={{ to: "/lifts", name: "Try it" }}
    >
      <div className={styles.next}>
        <Scene wide={nextScene} narrow={nextSceneNarrow} className={styles.scene}>
          {REASONS.map(({ lift, weight, why, lifter, pins }) => (
            <div key={lift} className={styles.reason}>
              <Picture src={lifter} alt="" className={styles.lifter} />
              <Pins pins={pins} wide={WIDE} narrow={NARROW} />
              <div className={styles.words}>
                <h3>{lift}</h3>
                <p className={styles.weight}>{weight}</p>
                <p>{why}</p>
              </div>
            </div>
          ))}
        </Scene>
        <fieldset className={tabs.tabs} aria-label="Why a weight is what it is">
          {REASONS.map(({ when, answer }, place) => (
            <label key={when} className={tabs.tab}>
              <input type="radio" name="reason" defaultChecked={place === 0} />
              <b>{when}</b>
              <span className={text.soft}>{answer}</span>
            </label>
          ))}
        </fieldset>
      </div>
    </Section>
  );
}
