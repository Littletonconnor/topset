import Link from "next/link";
import button from "../parts/button.module.css";
import { Picture } from "../parts/picture.tsx";
import icon from "../pictures/icon.png";
import styles from "./topBar.module.css";

const LINKS = [
  { to: "#how", name: "How it works" },
  { to: "#programs", name: "Programs" },
  { to: "#friends", name: "Friends" },
  { to: "#ai", name: "Your AI" },
  { to: "#price", name: "Price" },
] as const;

/** The name, the way around, and the way to the email box. `away` is every page but the home page. */
export function TopBar({ away = false }: { readonly away?: boolean }) {
  const name = (
    <>
      <Picture src={icon} alt="" className={styles.icon} first />
      Topset
    </>
  );
  return (
    <header className={styles.bar}>
      <div className={styles.name}>{away ? <Link href="/">{name}</Link> : name}</div>
      <nav className={styles.links} aria-label={away ? "Topset" : "On this page"}>
        {LINKS.map(({ to, name: section }) => (
          <a key={to} href={away ? `/${to}` : to}>
            {section}
          </a>
        ))}
      </nav>
      <a className={`${button.button} ${styles.notify}`} href={away ? "#join" : "#notify"}>
        Get notified
      </a>
    </header>
  );
}
