import button from "../parts/button.module.css";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import styles from "./price.module.css";

const QUESTIONS = [
  {
    ask: "When can I get it?",
    answer: "It’s being tested now. Leave your email and you’ll get one message, the day it’s on the App Store.",
  },
  {
    ask: "Can I bring my old workouts?",
    answer: "Yes, from Strong, Hevy, Fitbod or MacroFactor. Share the file to Topset.",
  },
  {
    ask: "Is my training private?",
    answer: "Yes. It’s never sold and there are no ads. Export every set or delete it all, any time.",
  },
  { ask: "Pounds or kilograms?", answer: "Either, rounded to the plates your gym has." },
] as const;

export function Price() {
  return (
    <Section id="price" topic="Price" title="One plan, with everything in it." rest="First week free.">
      <div className={styles.columns}>
        <div className={`${tile.tile} ${tile.gray} ${styles.plan}`}>
          <p className={styles.amount}>$24.99</p>
          <p className={text.lead}>a year, or $3.99 a month</p>
          <a className={`${button.button} ${styles.notify}`} href="#join">
            Tell me when it’s out
          </a>
          <p className={`${text.soft} ${styles.terms}`}>
            The first week is free. Cancel any time in your iPhone’s settings.
          </p>
        </div>
        <dl className={styles.questions}>
          {QUESTIONS.map(({ ask, answer }) => (
            <div key={ask}>
              <dt>{ask}</dt>
              <dd className={text.soft}>{answer}</dd>
            </div>
          ))}
        </dl>
      </div>
    </Section>
  );
}
