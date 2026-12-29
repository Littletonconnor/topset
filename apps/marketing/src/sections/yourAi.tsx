import { Phone } from "../parts/phone.tsx";
import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import aiLand from "../pictures/aiLand.webp";
import aiLandNarrow from "../pictures/aiLandNarrow.webp";
import change from "../pictures/change.avif";
import draft from "../pictures/draft.avif";
import logged from "../pictures/logged.avif";
import styles from "./yourAi.module.css";

const ASKS = [
  {
    what: "Write a program",
    how: "It reads your history first.",
    ask: "My squat has stalled. Write me a five-day program for the next eight weeks.",
    answer: "It’s in Topset for you to review: five days, with a lighter week 8. It starts when you accept.",
    screen: draft,
    alt: "Strength 5-Day, a program from Claude, with Accept, Reject and Edit first",
  },
  {
    what: "Change the one you’re on",
    how: "See every change before you accept.",
    ask: "My calves aren’t growing. What should I change?",
    answer: "You do 3 sets a week. I’ve drafted 7, spread over your two lower days. Have a look in Topset.",
    screen: change,
    alt: "More calf work, a change from Claude: 3 sets a week become 7, with Accept, Reject and Edit first",
  },
  {
    what: "Log a workout",
    how: "Say it the way you’d text it.",
    ask: "Log Thursday: squat 255 for three 6s, RDL 215 for three 8s, leg press 370 for three 12s.",
    answer: "Logged. Nine sets, and two new bests: squat and Romanian deadlift.",
    screen: logged,
    alt: "Thursday’s lower-body workout in Topset, with two new bests",
  },
] as const;

export function YourAi() {
  return (
    <Section
      id="ai"
      tone="gray"
      topic="Your own AI"
      title="Works with Claude and ChatGPT."
      rest="Ask there. Accept it in Topset."
    >
      <div className={styles.asks}>
        <Scene wide={aiLand} narrow={aiLandNarrow} className={styles.scene}>
          {ASKS.map(({ what, ask, answer, screen, alt }) => (
            <div key={what} className={styles.ask}>
              <div className={styles.chat}>
                <p className={styles.asked}>{ask}</p>
                <p className={styles.answered}>{answer}</p>
              </div>
              <Phone className={styles.phone} screen={screen} alt={alt} />
            </div>
          ))}
        </Scene>
        <fieldset className={styles.choices} aria-label="What you can ask for">
          {ASKS.map(({ what, how }, place) => (
            <label key={what} className={styles.choice}>
              <input type="radio" name="ask" defaultChecked={place === 0} />
              <b>{what}</b>
              <span className={text.soft}>{how}</span>
            </label>
          ))}
        </fieldset>
      </div>
      <p className={`${text.lead} ${styles.note}`}>
        No AI? You don’t need one. Topset does everything else on this page by itself.
      </p>
    </Section>
  );
}
