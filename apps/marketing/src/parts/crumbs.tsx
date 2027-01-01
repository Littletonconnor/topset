import Link from "next/link";
import styles from "./crumbs.module.css";

export interface CrumbsProps {
  /** This page's address, such as "/lifts/squat". */
  readonly path: string;
  readonly name: string;
  /** The page that lists this one and those like it. */
  readonly under: { readonly to: "/lifts" | "/programs"; readonly name: string };
}

const SITE = "https://gettopset.app";

/** Where this page sits, and the way up. Search results show the same path in place of the address. */
export function Crumbs({ path, name, under }: CrumbsProps) {
  const steps = [
    { name: "Topset", item: `${SITE}/` },
    { name: under.name, item: `${SITE}${under.to}/` },
    { name, item: `${SITE}${path}/` },
  ];
  const list = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: steps.map((step, place) => ({
      "@type": "ListItem",
      position: place + 1,
      name: step.name,
      item: step.item,
    })),
  };
  return (
    <nav className={styles.crumbs} aria-label="Where you are">
      <Link href={under.to} prefetch={false}>
        {under.name}
      </Link>
      <span aria-current="page">{name}</span>
      <script type="application/ld+json">{JSON.stringify(list)}</script>
    </nav>
  );
}
