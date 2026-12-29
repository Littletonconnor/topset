import { Phone } from "../parts/phone.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import draft from "../pictures/draft.webp";
import styles from "./yourAi.module.css";

export function YourAi() {
  return (
    <Section topic="Your own AI" title="Already use Claude or ChatGPT?" rest="Let it read your training.">
      <div className={`${tile.tile} ${tile.gray} ${styles.tile}`}>
        <div className={styles.words}>
          <p className={styles.asked}>My squat has stalled. Write me a five-day program for the next eight weeks.</p>
          <p className={styles.answered}>
            It’s in Topset for you to review: five days, 74 sets a week, with a lighter week 8. Nothing changes until
            you accept.
          </p>
          <p className={`${text.soft} ${styles.note}`}>
            It only sees your training if you connect it. Never connect one, and Topset still does everything on this
            page.
          </p>
        </div>
        <div className={styles.scene}>
          <Phone
            className={styles.phone}
            screen={draft}
            alt="A five-day strength program drafted by Claude, with Accept, Reject and Edit first"
          />
        </div>
      </div>
    </Section>
  );
}
