// A picture lit by the time of day is lit by the clock unless it is told
// otherwise. In the component gallery that makes a reviewed picture a day scene
// in one Mac run and a dusk one in the next, so every one there states its light.
import type { Problem } from "./problem.ts";

const DESIGN = "apps/ios/Packages/TopsetKit/Sources/DesignSystem/";
const DEFAULTS_TO_NOW = "light: TrailLight = .init(at: .now)";

/** What follows an opening bracket, up to the one that closes it. */
function inBrackets(text: string, start: number): string {
  let depth = 1;
  let at = start;
  while (depth > 0 && at < text.length) {
    if (text[at] === "(") {
      depth += 1;
    } else if (text[at] === ")") {
      depth -= 1;
    }
    at += 1;
  }
  return text.slice(start, at - 1);
}

export function checkGalleryLight(files: readonly string[], read: (file: string) => string): Problem[] {
  const design = files.filter((file) => file.startsWith(DESIGN) && file.endsWith(".swift"));
  const lit = design
    .map(read)
    .filter((text) => text.includes(DEFAULTS_TO_NOW))
    .flatMap((text) => [...text.matchAll(/struct (\w+): View/g)].map(([, name = ""]) => name));
  if (lit.length === 0) {
    return [];
  }
  const made = new RegExp(String.raw`\b(${lit.join("|")})\(`, "g");
  return design
    .filter((file) => file.startsWith(`${DESIGN}ComponentGallery`))
    .flatMap((file) => {
      const text = read(file);
      return [...text.matchAll(made)]
        .filter((call) => !inBrackets(text, call.index + call[0].length).includes("light: "))
        .map((call) => ({
          file,
          message: `${call[1]} takes its light from the clock, so its picture changes with the hour. Pass light: .day, .dusk or .night.`,
        }));
    });
}
