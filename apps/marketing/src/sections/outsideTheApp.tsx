import type { StaticImageData } from "next/image";
import { Phone } from "../parts/phone.tsx";
import { Section } from "../parts/section.tsx";
import shelf from "../parts/shelf.module.css";
import text from "../parts/text.module.css";
import tile from "../parts/tile.module.css";
import homeScreen from "../pictures/homeScreen.avif";
import lockScreen from "../pictures/lockScreen.avif";
import otherApp from "../pictures/otherApp.avif";
import styles from "./outsideTheApp.module.css";

interface Place {
  readonly title: string;
  readonly what: string;
  readonly screen: StaticImageData;
  readonly alt: string;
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
  },
  {
    title: "While you’re in another app",
    what: "Rest runs in the Dynamic Island.",
    screen: otherApp,
    alt: "Another app open, with the rest timer and next set in the Dynamic Island",
  },
];

export function OutsideTheApp() {
  const places = (
    <ul className={`${shelf.shelf} ${styles.places}`}>
      {PLACES.map(({ title, what, screen, alt }) => (
        <li key={title} className={`${tile.tile} ${tile.night} ${styles.place}`}>
          <div className={styles.words}>
            <h3 className={text.heading}>{title}</h3>
            <p>{what}</p>
          </div>
          <Phone className={styles.phone} screen={screen} alt={alt} />
        </li>
      ))}
    </ul>
  );
  return (
    <Section
      tone="night"
      title="Your next set is wherever you look."
      rest="Widgets, the Lock Screen and the Dynamic Island. No need to open the app."
      wide={places}
    />
  );
}
