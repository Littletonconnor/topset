import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import firstTime from "../pictures/firstTime.webp";
import goesUp from "../pictures/goesUp.webp";
import stays from "../pictures/stays.webp";
import styles from "./nextWeight.module.css";

const REASONS = [
  { picture: goesUp, title: "You hit every rep, so it goes up.", why: "8, 8, 8 at 190 last time. Today is 195." },
  { picture: stays, title: "You’re close, so it stays.", why: "10, 9, 8 last time. Add one rep to any set." },
  {
    picture: firstTime,
    title: "It’s new, so it makes a guess.",
    why: "Your squat sets the first deadlift. Your sets take it from there.",
  },
] as const;

export function NextWeight() {
  return (
    <Section
      id="how"
      tone="gray"
      topic="Your next weight"
      title="Every weight has a reason."
      rest="Tap the number and Topset shows you why."
    >
      <ul className={tile.row}>
        {REASONS.map(({ picture, title, why }) => (
          <li key={title} className={`${tile.tile} ${tile.white}`}>
            <Picture src={picture} alt="" className={styles.picture} />
            <div className={styles.words}>
              <h3 className={text.heading}>{title}</h3>
              <p className={text.soft}>{why}</p>
            </div>
          </li>
        ))}
      </ul>
    </Section>
  );
}
