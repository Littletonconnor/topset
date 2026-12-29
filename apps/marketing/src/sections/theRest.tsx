import type { StaticImageData } from "next/image";
import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import bodyWeight from "../pictures/bodyWeight.webp";
import calendar from "../pictures/calendar.webp";
import cardio from "../pictures/cardio.webp";
import newBest from "../pictures/newBest.webp";
import podium from "../pictures/podium.webp";
import swap from "../pictures/swap.webp";
import styles from "./theRest.module.css";

interface Part {
  readonly title: string;
  readonly what: string;
  readonly picture: StaticImageData;
  /** Reaches both edges of its tile, instead of sitting in it as a card that fades out. */
  readonly fills?: boolean;
}

const PARTS: readonly Part[] = [
  { title: "A new best, called out", what: "See what went well, and next time’s weights.", picture: newBest },
  { title: "Someone’s on the rack?", what: "Swap to a lift for the same muscles.", picture: swap },
  {
    title: "Cardio counts too",
    what: "Runs, rides, classes and steps, on their own page.",
    picture: cardio,
    fills: true,
  },
  { title: "Every day you trained", what: "Tap a day to see the workout.", picture: calendar },
  {
    title: "Settle it with a challenge",
    what: "Tug of war, bingo, or first to 100 push-ups.",
    picture: podium,
    fills: true,
  },
  { title: "Your weight, averaged", what: "One heavy morning won’t move it.", picture: bodyWeight },
];

export function TheRest() {
  return (
    <Section
      tone="gray"
      topic="And the rest"
      title="All of it is included."
      rest={"No\u00A0higher plan to upgrade to."}
    >
      <ul className={tile.row}>
        {PARTS.map(({ title, what, picture, fills }) => (
          <li key={title} className={`${tile.tile} ${tile.white} ${styles.part}`}>
            <div className={styles.words}>
              <h3 className={text.heading}>{title}</h3>
              <p className={text.soft}>{what}</p>
            </div>
            <Picture src={picture} alt="" className={fills === true ? styles.fills : styles.card} />
          </li>
        ))}
      </ul>
    </Section>
  );
}
