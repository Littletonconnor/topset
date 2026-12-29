import Link from "next/link";
import { LIFT_LINKS } from "../parts/liftPages.ts";
import styles from "./footer.module.css";

const PAGES = [
  { to: "https://mcp.gettopset.app/support", name: "Help" },
  { to: "https://mcp.gettopset.app/privacy", name: "Privacy" },
  { to: "https://mcp.gettopset.app/terms", name: "Terms" },
] as const;

export function Footer() {
  return (
    <footer className={styles.footer}>
      <nav className={styles.lifts} aria-label="Calculators">
        <h2>What to lift next</h2>
        {LIFT_LINKS.map(({ slug, name }) => (
          <Link key={slug} href={`/lifts/${slug}`} prefetch={false}>
            {name}
          </Link>
        ))}
      </nav>
      <p>Topset. The training shown is made up.</p>
      {PAGES.map(({ to, name }) => (
        <a key={to} href={to}>
          {name}
        </a>
      ))}
    </footer>
  );
}
