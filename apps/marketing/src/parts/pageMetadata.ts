import type { Metadata } from "next";

interface PageAbout {
  /** The page's own address, such as "/lifts/squat". */
  readonly path: string;
  /** The words people search for come first. */
  readonly title: string;
  readonly about: string;
}

/** What a search result and a shared link say about one page. */
export function pageMetadata({ path, title, about }: PageAbout): Metadata {
  const url = `${path}/`;
  return {
    title: `${title} | Topset`,
    description: about,
    alternates: { canonical: url },
    openGraph: { title, description: about, url, siteName: "Topset", type: "website" },
  };
}
