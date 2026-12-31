import type { Metadata } from "next";
import { readFileSync } from "node:fs";
import { join } from "node:path";

/** The picture a shared link shows. A page that names its own `openGraph` loses the home page's unless it says so. */
const PICTURE = {
  url: "/opengraph-image.jpg",
  width: 1200,
  height: 630,
  alt: readFileSync(join(process.cwd(), "src/app/opengraph-image.alt.txt"), "utf8").trim(),
};

/** The longest title and description a search result shows whole. */
const SITE = " | Topset";
const TITLE_FITS = 60;
const ABOUT_FITS = 155;

/** The first of these that a search result shows whole after the page's own words, or the words alone. */
function withRoomFor(words: string, endings: readonly string[], fits: number): string {
  return words + (endings.find((ending) => (words + ending).length <= fits) ?? "");
}

interface PageAbout {
  /** The page's own address, such as "/lifts/squat". */
  readonly path: string;
  /** The words people search for come first. */
  readonly title: string;
  /** What follows the title where it fits, the fullest first. */
  readonly titleEndings?: readonly string[];
  readonly about: string;
  readonly aboutEndings?: readonly string[];
}

/** What a search result and a shared link say about one page. */
export function pageMetadata(page: PageAbout): Metadata {
  const { path, titleEndings = [], aboutEndings = [] } = page;
  const url = `${path}/`;
  const title = withRoomFor(page.title, titleEndings, TITLE_FITS - SITE.length);
  const description = withRoomFor(page.about, aboutEndings, ABOUT_FITS);
  return {
    title: `${title}${SITE}`,
    description,
    alternates: { canonical: url },
    openGraph: { title, description, url, siteName: "Topset", type: "website", images: [PICTURE] },
  };
}
