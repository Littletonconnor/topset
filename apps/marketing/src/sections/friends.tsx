import { Picture } from "../parts/picture.tsx";
import { Podium } from "../parts/podium.tsx";
import { Scene } from "../parts/scene.tsx";
import { Section } from "../parts/section.tsx";
import jo from "../pictures/faceJo.avif";
import riley from "../pictures/faceRiley.avif";
import you from "../pictures/faceYou.avif";
import podiumScene from "../pictures/podiumScene.webp";
import bench from "../pictures/recordBench.avif";
import deadlift from "../pictures/recordDeadlift.avif";
import mile from "../pictures/recordMile.avif";
import squat from "../pictures/recordSquat.avif";
import styles from "./friends.module.css";

// Made-up lifters, as everywhere on the page.
const RECORDS = [
  { lift: "Squat, est. max", best: "332 lb", who: "You", face: you, picture: squat },
  { lift: "Bench, est. max", best: "274 lb", who: "Riley", face: riley, picture: bench },
  { lift: "Deadlift, est. max", best: "405 lb", who: "Riley", face: riley, picture: deadlift },
  { lift: "Fastest mile", best: "6:42", who: "Jo", face: jo, picture: mile },
] as const;

export function Friends() {
  return (
    <Section tone="gray" topic="Leaderboard" title="See who’s strongest." rest="Then go and take the record.">
      <div className={styles.board}>
        <Scene wide={podiumScene} className={styles.trophies}>
          <h3>Trophies</h3>
          <p>One for every challenge you win.</p>
          <Podium className={styles.podium} />
        </Scene>
        <ul className={styles.records}>
          {RECORDS.map(({ lift, best, who, face, picture }) => (
            <li key={lift} className={styles.record}>
              <Picture src={picture} alt="" className={styles.picture} />
              <h3>{lift}</h3>
              <p className={styles.best}>{best}</p>
              <p className={styles.who}>
                <Picture src={face} alt="" />
                {who}
              </p>
            </li>
          ))}
        </ul>
      </div>
    </Section>
  );
}
