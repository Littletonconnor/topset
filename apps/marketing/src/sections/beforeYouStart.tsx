import type { ProgramPage } from "../parts/programPages.ts";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./beforeYouStart.module.css";

const LONG = "Four to eight weeks, with the last one lighter. Then start it again at your new weights.";
const BY_PERCENT = "Four weeks at a time: three that climb and a lighter one. Then go again with a little more.";

/** Three things people ask before they start a program. */
export function BeforeYouStart({ page }: { readonly page: ProgramPage }) {
  const percent = page.version.days.some(({ lifts }) => lifts.some((lift) => lift.percent !== undefined));
  const questions = [{ ask: "How long do you run it?", answer: percent ? BY_PERCENT : LONG }, ...page.questions];
  return (
    <Section topic="Good to know" title="Before you start.">
      <div className={styles.questions}>
        {questions.map(({ ask, answer }) => (
          <div key={ask} className={styles.question}>
            <h3 className={text.heading}>{ask}</h3>
            <p className={text.soft}>{answer}</p>
          </div>
        ))}
      </div>
    </Section>
  );
}
