import Link from "next/link";
import button from "../parts/button.module.css";
import { Menu } from "../parts/menu.tsx";
import { Picture } from "../parts/picture.tsx";
import icon from "../pictures/icon.png";
import styles from "./topBar.module.css";

const LINKS = [
  { to: "/#how", name: "How it works" },
  { to: "/programs", name: "Programs" },
  { to: "/lifts", name: "Calculators" },
  { to: "/#friends", name: "Friends" },
  { to: "/#ai", name: "Your AI" },
  { to: "/#price", name: "Price" },
] as const;

const links = LINKS.map(({ to, name }) => (
  <Link key={to} href={to} prefetch={false}>
    {name}
  </Link>
));

/** The name, the way around, and the way to the email box. It stays at the top of every page. */
export function TopBar() {
  return (
    <header className={styles.top}>
      <div className={styles.bar}>
        <Link className={styles.name} href="/" prefetch={false}>
          <Picture src={icon} alt="" className={styles.icon} first />
          Topset
        </Link>
        <nav className={styles.links} aria-label="Topset">
          {links}
        </nav>
        <a className={`${button.button} ${styles.notify}`} href="#join">
          Get notified
        </a>
        <Menu>{links}</Menu>
      </div>
    </header>
  );
}
