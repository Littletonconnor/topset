import styles from "./footer.module.css";

const PAGES = [
  { to: "https://mcp.gettopset.app/support", name: "Help" },
  { to: "https://mcp.gettopset.app/privacy", name: "Privacy" },
  { to: "https://mcp.gettopset.app/terms", name: "Terms" },
] as const;

export function Footer() {
  return (
    <footer className={styles.footer}>
      <p>Topset. The training shown is made up.</p>
      {PAGES.map(({ to, name }) => (
        <a key={to} href={to}>
          {name}
        </a>
      ))}
    </footer>
  );
}
