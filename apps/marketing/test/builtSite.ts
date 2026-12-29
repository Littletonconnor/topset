// Reads the site `next build` wrote to out/, the way a browser would find it.
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { gzipSync } from "node:zlib";

const OUT = join(import.meta.dirname, "../out");

export const builtPage = (name: string): string => readFileSync(join(OUT, name), "utf8");

/** Every value of an attribute in a page, such as each image's src. */
export function attributes(html: string, tag: string, attribute: string): string[] {
  const pattern = new RegExp(`<${tag}\\b[^>]*?\\s${attribute}="([^"]*)"`, "g");
  return [...html.matchAll(pattern)].map((match) => match[1] ?? "");
}

export const isBuilt = (path: string): boolean => existsSync(join(OUT, path));

const kilobytes = (bytes: number): number => Math.round(bytes / 1024);

/** What the scripts a page loads weigh as they are sent. */
export function scriptWeight(html: string): number {
  const files = new Set(attributes(html, "script", "src"));
  return kilobytes([...files].reduce((sum, file) => sum + gzipSync(readFileSync(join(OUT, file))).length, 0));
}

/** What every picture on the page weighs. The share card, a JPEG, is fetched by other apps and never by a visitor. */
export function pictureWeight(): number {
  const media = join(OUT, "_next/static/media");
  const pictures = readdirSync(media).filter((file) => file.endsWith(".webp"));
  return kilobytes(pictures.reduce((sum, file) => sum + statSync(join(media, file)).size, 0));
}
