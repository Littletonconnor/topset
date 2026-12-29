import styles from "./mainPoints.module.css";

const POINTS = [
  { to: "#how", point: "Know your next weight", how: "Worked out after every set." },
  { to: "#programs", point: "Follow a program", how: "34 ready, or build your own." },
  { to: "#friends", point: "Challenge friends", how: "15 ways to compete." },
  { to: "#ai", point: "Use your own AI", how: "Claude or ChatGPT, if you like." },
] as const;

/** What Topset does, in the order the page shows it. Each one goes to its section. */
export function MainPoints() {
  return (
    <div className={styles.strip}>
      <ul className={styles.points}>
        {POINTS.map(({ to, point, how }) => (
          <li key={to}>
            <a href={to}>
              <b>{point}</b> {how}
            </a>
          </li>
        ))}
      </ul>
    </div>
  );
}
