import type { Route } from "next";
import Link from "next/link";
import { LIFT_LINKS } from "../parts/liftPages.ts";
import { programPage } from "../parts/programPages.ts";
import styles from "./footer.module.css";

type To = Route<`/programs/${string}` | `/lifts/${string}`> | Route;

interface Column {
  readonly title: string;
  readonly links: readonly { readonly to: To; readonly name: string }[];
}

const programs = (ids: readonly string[]) =>
  ids.map((id) => ({ to: `/programs/${id}` as const, name: programPage(id).search }));

const COLUMNS: readonly Column[] = [
  {
    title: "Programs",
    links: [
      ...programs([
        "first-full-body",
        "push-pull-legs",
        "muscle-all-over",
        "stronger-big-lifts",
        "bigger-bench",
        "glutes-and-legs-first",
        "powerlifting",
      ]),
      { to: "/programs", name: "All programs" },
    ],
  },
  {
    title: "Train at home",
    links: programs([
      "dumbbells-and-a-bench",
      "barbell-and-a-rack",
      "just-kettlebells",
      "just-bands",
      "no-weights",
      "first-pull-up",
      "first-push-up",
    ]),
  },
  {
    title: "Calculators",
    links: LIFT_LINKS.map(({ slug, name }) => ({ to: `/lifts/${slug}` as const, name })),
  },
  {
    title: "Topset",
    links: [
      { to: "/#how", name: "How it works" },
      { to: "/#price", name: "Price" },
      { to: "https://mcp.gettopset.app/support", name: "Help" },
      { to: "https://mcp.gettopset.app/privacy", name: "Privacy" },
      { to: "https://mcp.gettopset.app/terms", name: "Terms" },
    ],
  },
];

/** The way to everything else, on every page. */
export function Footer() {
  return (
    <footer className={styles.footer}>
      <div className={styles.columns}>
        {COLUMNS.map(({ title, links }) => (
          <nav key={title} aria-label={title}>
            <h2>{title}</h2>
            <ul>
              {links.map(({ to, name }) => (
                <li key={to}>
                  <Link href={to} prefetch={false}>
                    {name}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>
        ))}
      </div>
      <p>The training shown is made up.</p>
    </footer>
  );
}
