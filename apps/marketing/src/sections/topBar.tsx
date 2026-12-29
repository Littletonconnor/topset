import button from "../parts/button.module.css";
import { Picture } from "../parts/picture.tsx";
import icon from "../pictures/icon.png";
import styles from "./topBar.module.css";

const LINKS = [
  { to: "#how", name: "How it works" },
  { to: "#programs", name: "Programs" },
  { to: "#friends", name: "Friends" },
  { to: "#price", name: "Price" },
] as const;

export function TopBar() {
  return (
    <header className={styles.bar}>
      <span className={styles.name}>
        <Picture src={icon} alt="" className={styles.icon} first />
        Topset
      </span>
      <nav className={styles.links} aria-label="On this page">
        {LINKS.map(({ to, name }) => (
          <a key={to} href={to}>
            {name}
          </a>
        ))}
      </nav>
      <a className={`${button.button} ${styles.notify}`} href="#notify">
        Get notified
      </a>
    </header>
  );
}
