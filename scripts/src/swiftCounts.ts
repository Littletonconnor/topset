// "1 workouts", "1 sets have no RPE": a number the app works out, beside a word
// that is only right for two or more. Six fixes shipped for this one mistake.
// This finds each such sentence with nothing near it that handles one. Some are
// fine because the number is never one, so the count may only fall
// (scripts/ratchets.json): a new one is refused, and an old one stays until
// someone gives it a singular.
import type { Problem } from "./problem.ts";
import { RATCHETS_FILE } from "./ratchets.ts";
import { KIT_CODE } from "./swiftSource.ts";

const NOUNS =
  "bests|challenges|changes|days|exercises|friends|gyms|hours|kilometers|lifts|miles|minutes|months|muscles|others|people|photos|programs|races|reps|rounds|runs|seconds|sessions|sets|times|walks|weeks|workouts|years";
/** `\(count) more sets`: an interpolation with its nested calls, then a plural. */
const COUNTED = new RegExp(
  String.raw`(?<!\) of )\\\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\) (?:(?:more|fewer|hard|logged|working) )?(${NOUNS})\b`,
  "g",
);
/** A test for one, or a floor above it, close enough to be about this number. */
const SINGULAR = /[!=]= ?"?1\b|\bcase \.?\.?1\b|[<>]=? ?[12]\b|\binflect: true|\bcounted\(/;
const COMMENT = /^\s*\/\//;
/** Previews, seeds and logs, which no lifter reads. */
const NOT_READ = /\/(?:ComponentGallery|DemoSeed)[^/]*\.swift$/;
const LINES_ABOVE = 6;
const LINES_BELOW = 3;

export interface BareCount {
  readonly file: string;
  readonly line: number;
  readonly noun: string;
}

export function findBareCounts(files: readonly string[], read: (file: string) => string): BareCount[] {
  return files
    .filter((file) => KIT_CODE.test(file) && file.includes("/Sources/") && !NOT_READ.test(file))
    .flatMap((file) => {
      const lines = read(file).split("\n");
      return lines.flatMap((line, index) => {
        if (COMMENT.test(line)) {
          return [];
        }
        const near = lines.slice(Math.max(0, index - LINES_ABOVE), index + LINES_BELOW + 1).join("\n");
        if (SINGULAR.test(near)) {
          return [];
        }
        return [...line.matchAll(COUNTED)].map(([, noun = ""]) => ({ file, line: index + 1, noun }));
      });
    });
}

/** Each place in a file this work changed, when there are more places than the bar. */
export function checkBareCounts(recorded: number, counts: readonly BareCount[], changed: readonly string[]): Problem[] {
  if (counts.length <= recorded) {
    return [];
  }
  const touched = counts.filter(({ file }) => changed.includes(file));
  return (touched.length === 0 ? counts : touched).map(({ file, line, noun }) => ({
    file: `${file}:${line}`,
    message:
      `With one, this reads "1 ${noun}". Write the singular beside it: count == 1 ? "1 ${noun.replace(/s$/, "")}" : "\\(count) ${noun}". ` +
      `${counts.length} places have none and the bar is ${recorded} (bareCounts in ${RATCHETS_FILE}).`,
  }));
}
