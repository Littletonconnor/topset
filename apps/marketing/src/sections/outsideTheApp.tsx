import type { StaticImageData } from "next/image";
import { Phone } from "../parts/phone.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import homeScreen from "../pictures/homeScreen.webp";
import lockScreen from "../pictures/lockScreen.webp";
import otherApp from "../pictures/otherApp.webp";
import styles from "./outsideTheApp.module.css";

interface Place {
  readonly title: string;
  readonly what: string;
  readonly screen: StaticImageData;
  readonly alt: string;
  /** Shows the bottom of the phone, above the words, where the timer is. */
  readonly low?: boolean;
}

const PLACES: readonly Place[] = [
  {
    title: "On your Home Screen",
    what: "What’s next, and how your week is going.",
    screen: homeScreen,
    alt: "Home Screen widgets: the next workout, and three of four done this week",
  },
  {
    title: "On your Lock Screen",
    what: "Your rest and your next set. Tap the check from there.",
    screen: lockScreen,
    alt: "The Lock Screen between sets: 1:32 of rest left, then 190 by 6",
    low: true,
  },
  {
    title: "While you’re in another app",
    what: "Rest runs in the Dynamic Island.",
    screen: otherApp,
    alt: "Another app open, with the rest timer and next set in the Dynamic Island",
  },
];

export function OutsideTheApp() {
  return (
    <Section
      tone="night"
      topic="Outside the app"
      title="You don’t even have to open it."
      rest="Your next set is wherever you look."
    >
      <ul className={tile.row}>
        {PLACES.map(({ title, what, screen, alt, low }) => (
          <li key={title} className={`${tile.tile} ${tile.night} ${low === true ? styles.low : styles.place}`}>
            <div className={styles.words}>
              <h3 className={text.heading}>{title}</h3>
              <p>{what}</p>
            </div>
            <div className={styles.scene}>
              <Phone className={styles.phone} screen={screen} alt={alt} />
            </div>
          </li>
        ))}
      </ul>
    </Section>
  );
}
