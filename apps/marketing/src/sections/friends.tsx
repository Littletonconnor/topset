import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import alex from "../pictures/faceAlex.webp";
import jo from "../pictures/faceJo.webp";
import maya from "../pictures/faceMaya.webp";
import riley from "../pictures/faceRiley.webp";
import you from "../pictures/faceYou.webp";
import added from "../pictures/recordAdded.webp";
import bench from "../pictures/recordBench.webp";
import deadlift from "../pictures/recordDeadlift.webp";
import distance from "../pictures/recordDistance.webp";
import mile from "../pictures/recordMile.webp";
import press from "../pictures/recordPress.webp";
import pullUps from "../pictures/recordPullUps.webp";
import squat from "../pictures/recordSquat.webp";
import styles from "./friends.module.css";

// Made-up lifters, as everywhere on the page.
const RECORDS = [
  { lift: "Bench press", best: "274 lb", estimated: true, who: "Riley", face: riley, picture: bench },
  { lift: "Squat", best: "332 lb", estimated: true, who: "You", face: you, picture: squat },
  { lift: "Deadlift", best: "405 lb", estimated: true, who: "Riley", face: riley, picture: deadlift },
  { lift: "Overhead press", best: "158 lb", estimated: true, who: "Alex", face: alex, picture: press },
  { lift: "Pull-ups", best: "14 reps", estimated: false, who: "Maya", face: maya, picture: pullUps },
  { lift: "Most added", best: "+45 lb", estimated: true, who: "Jo", face: jo, picture: added },
  { lift: "Fastest mile", best: "6:42", estimated: false, who: "Jo", face: jo, picture: mile },
  { lift: "Longest walk or run", best: "8.2 mi", estimated: false, who: "Maya", face: maya, picture: distance },
] as const;

export function Friends() {
  return (
    <Section
      id="friends"
      tone="gray"
      topic="Friends"
      title="Who holds the squat record?"
      rest="Every lift has a name on it. Go and take one."
    >
      <ul className={styles.records}>
        {RECORDS.map(({ lift, best, estimated, who, face, picture }) => (
          <li key={lift} className={styles.record}>
            <Picture src={picture} alt="" className={styles.picture} />
            <h3>{lift}</h3>
            <p className={styles.best}>
              {best}
              {estimated && <small> est. max</small>}
            </p>
            <p className={styles.who}>
              <Picture src={face} alt="" />
              {who}
            </p>
          </li>
        ))}
      </ul>
    </Section>
  );
}
