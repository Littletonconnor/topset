import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import { TugOfWar } from "../parts/tugOfWar.tsx";
import deck from "../pictures/gameDeck.avif";
import pushUps from "../pictures/gamePushUps.avif";
import raise from "../pictures/gameRaise.avif";
import styles from "./challenges.module.css";

/** Three of the others. `isDay` puts dark words on a light sky. */
const GAMES = [
  { name: "Raise the bar", how: "Add the most to one lift.", picture: raise, isDay: true },
  { name: "First to 100 push-ups", how: "A few at a time counts.", picture: pushUps, isDay: false },
  { name: "Deck of cards", how: "Fastest through the deck wins.", picture: deck, isDay: false },
] as const;

export function Challenges() {
  const games = (
    <ul className={styles.games}>
      {GAMES.map(({ name, how, picture, isDay }) => (
        <li key={name} className={isDay ? styles.day : undefined}>
          <Picture src={picture} alt="" />
          <h4>{name}</h4>
          <p>{how}</p>
        </li>
      ))}
    </ul>
  );
  return (
    <Section
      id="friends"
      topic="Friends"
      title="Challenge your friends."
      rest="Every workout counts toward the win."
      wide={games}
    >
      <TugOfWar />
      <h3 className={styles.more}>
        15 ways to compete. <span>One on one, or the whole group.</span>
      </h3>
    </Section>
  );
}
