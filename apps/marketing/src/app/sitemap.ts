import type { MetadataRoute } from "next";
import { PROGRAMS } from "../parts/catalog.ts";
import { LIFT_LINKS } from "../parts/liftPages.ts";

/** Written once, with the rest of the site. */
export const dynamic = "force-static";

/** Every page, for search engines. */
export default function sitemap(): MetadataRoute.Sitemap {
  const pages = [
    "",
    "programs/",
    "lifts/",
    ...PROGRAMS.map(({ id }) => `programs/${id}/`),
    ...LIFT_LINKS.map(({ slug }) => `lifts/${slug}/`),
  ];
  return pages.map((page) => ({ url: `https://gettopset.app/${page}` }));
}
