// Reads the site `next build` wrote to out/, the way a browser would find it.
import { existsSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { gzipSync } from "node:zlib";

const OUT = join(import.meta.dirname, "../out");
const SITE = "https://gettopset.app";

export const builtPage = (name: string): string => readFileSync(join(OUT, name), "utf8");

/** The page an address such as "/lifts/squat/" opens, or nothing when there is none. */
export function pageAt(address: string): string {
  const file = join(OUT, address, "index.html");
  return existsSync(file) ? readFileSync(file, "utf8") : "";
}

/** Every page the sitemap names. */
export const addresses = [...builtPage("sitemap.xml").matchAll(/<loc>([^<]+)<\/loc>/g)].map(([, url = ""]) =>
  url.slice(SITE.length),
);

/** Every value of an attribute in a page, such as each image's src. */
export function attributes(html: string, tag: string, attribute: string): string[] {
  const pattern = new RegExp(`<${tag}\\b[^>]*?\\s${attribute}="([^"]*)"`, "g");
  return [...html.matchAll(pattern)].map((match) => match[1] ?? "");
}

export const isBuilt = (path: string): boolean => existsSync(join(OUT, path));

const kilobytes = (bytes: number): number => Math.round(bytes / 1024);

/** What the scripts a page loads weigh as they are sent. Only browsers from before 2018 fetch a `noModule` one. */
export function scriptWeight(html: string): number {
  const files = new Set(attributes(html.replaceAll(/<script[^>]*\bnoModule\b[^>]*>/gi, ""), "script", "src"));
  return kilobytes([...files].reduce((sum, file) => sum + gzipSync(readFileSync(join(OUT, file))).length, 0));
}

/** Every picture a page shows, once each, with both sizes of one drawn for a phone and for a wide window. */
export const picturesIn = (html: string): string[] => [
  ...new Set([
    ...attributes(html, "img", "src"),
    ...attributes(html, "source", "srcSet"),
    ...attributes(html, "image", "href"),
  ]),
];

/** What every picture on a page weighs, with the drawings compressed as they are sent. */
export function pictureWeight(html: string): number {
  const sizes = picturesIn(html).map((file) => {
    const path = join(OUT, file);
    return file.endsWith(".svg") ? gzipSync(readFileSync(path)).length : statSync(path).size;
  });
  return kilobytes(sizes.reduce((sum, size) => sum + size, 0));
}
