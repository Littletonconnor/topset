import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import shelves from "../parts/shelf.module.css";
import text from "../parts/text.module.css";
import bench from "../pictures/programBench.webp";
import deadlift from "../pictures/programDeadlift.webp";
import kettlebell from "../pictures/programKettlebell.webp";
import pullUp from "../pictures/programPullUp.webp";
import run from "../pictures/programRun.webp";
import squat from "../pictures/programSquat.webp";
import styles from "./programs.module.css";

const PROGRAMS = [
  { name: "First Barbell Lifts", days: "3 days a week", picture: squat },
  { name: "Bigger Bench", days: "4 days a week", picture: bench },
  { name: "Stronger Big Lifts", days: "2 to 5 days a week", picture: deadlift },
  { name: "First Pull-Up", days: "3 days a week", picture: pullUp },
  { name: "Just Kettlebells", days: "3 days a week", picture: kettlebell },
  { name: "Stronger Runner", days: "2 days a week", picture: run },
] as const;

export function Programs() {
  const shelf = (
    <ul className={shelves.shelf}>
      {PROGRAMS.map(({ name, days, picture }) => (
        <li key={name} className={styles.program}>
          <Picture src={picture} alt="" className={styles.picture} />
          <div className={styles.words}>
            <h3>{name}</h3>
            <p className={text.soft}>{days}</p>
          </div>
        </li>
      ))}
    </ul>
  );
  return (
    <Section
      id="programs"
      topic="Programs"
      title="34 programs, ready to start."
      rest="Or build your own, set by set."
      wide={shelf}
    />
  );
}
