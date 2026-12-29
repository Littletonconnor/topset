import { guideFor } from "../parts/catalog.ts";
import { stepOf } from "../parts/drawings.ts";
import type { LiftPage } from "../parts/liftPages.ts";
import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./howTo.module.css";

/** "Stuck halfway? Let your elbows flare sooner." The question stands out; a tip without one is all advice. */
function Tip({ tip }: { readonly tip: string }) {
  const [ask, answer] = tip.split("? ");
  return (
    <li>
      {answer === undefined ? (
        tip
      ) : (
        <>
          <b>{ask}?</b> <span className={text.soft}>{answer}</span>
        </>
      )}
    </li>
  );
}

/** The lift drawn at each point of the rep, with one thing to think about there. */
export function HowTo({ lift }: { readonly lift: LiftPage }) {
  const { cues, tips } = guideFor(lift.exercise);
  return (
    <Section topic={lift.how} title="One thing to think about at each point.">
      <div className={styles.width}>
        <ol className={`${styles.steps} ${cues.length === 3 ? styles.three : ""}`}>
          {cues.map(({ phase, cue, why }, place) => (
            <li key={cue} className={styles.step}>
              <Picture
                src={stepOf(lift.exercise, place + 1)}
                alt={`${lift.short}: ${phase}`}
                className={styles.drawing}
              />
              <div className={styles.words}>
                <p className={text.soft}>{phase}</p>
                <h3 className={styles.cue}>{cue}</h3>
                <p className={`${text.soft} ${styles.why}`}>{why}</p>
              </div>
            </li>
          ))}
        </ol>
      </div>
      <ul className={styles.tips}>
        {tips.map(({ tip }) => (
          <Tip key={tip} tip={tip} />
        ))}
      </ul>
    </Section>
  );
}
