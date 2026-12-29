import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import { TugOfWar } from "../parts/tugOfWar.tsx";
import ball from "../pictures/gameBall.avif";
import bingo from "../pictures/gameBingo.avif";
import deck from "../pictures/gameDeck.avif";
import hang from "../pictures/gameHang.avif";
import miles from "../pictures/gameMiles.avif";
import pushUps from "../pictures/gamePushUps.avif";
import raise from "../pictures/gameRaise.avif";
import relay from "../pictures/gameRelay.avif";
import sun from "../pictures/gameSun.webp";
import styles from "./challenges.module.css";

const POINTS = [
  { point: "Every set counts", why: "Do your normal workouts. Each set you finish pulls the rope." },
  { point: "Fair at any strength", why: "You each pull with your own plan, so a beginner can beat a veteran." },
  { point: "Play for something", why: "Set the stakes when you start. Loser buys the coffee." },
] as const;

/** Nine of the others. `isDay` puts dark words on a light sky. */
const GAMES = [
  { name: "Raise the bar", how: "Add the most to one lift.", picture: raise, isDay: true },
  { name: "First to 100 push-ups", how: "A few at a time counts.", picture: pushUps, isDay: false },
  { name: "Deck of cards", how: "Fastest through the deck wins.", picture: deck, isDay: false },
  { name: "Relay", how: "Run your part, then hand over.", picture: relay, isDay: false },
  { name: "Longest dead hang", how: "Hang from a bar. Longest wins.", picture: hang, isDay: true },
  { name: "Bingo", how: "Work out to tick squares.", picture: bingo, isDay: false },
  { name: "Keep the sun up", how: "It sinks every night. Lift it together.", picture: sun, isDay: false },
  { name: "Pass the ball", how: "Work out, then throw it to a friend.", picture: ball, isDay: false },
  { name: "First to 26.2 miles", how: "Walks and runs add up.", picture: miles, isDay: true },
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
      <ul className={styles.points}>
        {POINTS.map(({ point, why }) => (
          <li key={point}>
            <h3 className={text.heading}>{point}</h3>
            <p className={text.soft}>{why}</p>
          </li>
        ))}
      </ul>
      <h3 className={styles.more}>
        15 ways to compete. <span>One on one, or the whole group.</span>
      </h3>
    </Section>
  );
}
