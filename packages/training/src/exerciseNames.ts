// Exercise names as canonical words, so every app's spelling of one lift reads
// the same: "Skullcrusher (EZ Bar)", "EZ-bar skull crushers" and "EZ-Bar Skull
// Crusher" are all ["ez", "skull", "crusher"]. Both the server's search and the
// phone's import read names through this, and the Swift port runs the same
// fixture, so a name means one thing everywhere.
import { PHRASE_RULES, WORD_RULES } from "./exerciseWordRules.ts";

/** Words that say nothing about the movement: "with", "grip" and superset tags such as "SS1". */
const FILLER = new Set(["the", "a", "an", "with", "on", "of", "and", "to", "x", "w", "using", "in", "for", "grip"]);

/** Equipment and attachments: what a lift is done with, not what it is. */
export const GEAR: ReadonlySet<string> = new Set([
  "barbell",
  "dumbbell",
  "cable",
  "machine",
  "hammerstrength",
  "kettlebell",
  "smith",
  "band",
  "ez",
  "rope",
  "trapbar",
  "landmine",
  "suspension",
  "plate",
  "bar",
  "vbar",
  "bodyweight",
  "sled",
]);

/** Words a name may say or leave out of the same lift: "Seated", "Triceps" in "Overhead Triceps Extension". */
export const SOFT: ReadonlySet<string> = new Set([
  "seated",
  "standing",
  "tricep",
  "bicep",
  "bentover",
  "overhand",
  "close",
  "wide",
  "neutral",
  "pronated",
  "supinated",
  "conventional",
  "strict",
  "weighted",
  "alternating",
  "flat",
]);

/** Where the body is: two names that each say a different one are different lifts. */
export const POSTURE: ReadonlySet<string> = new Set(["seated", "standing", "lying", "kneeling", "incline", "decline"]);

/** Trailing "s" off a plural: "curls" → "curl"; "press", "plus" and short words stay. */
function singular(word: string): string {
  const keep = word.length <= 3 || word.endsWith("ss") || word.endsWith("us") || word.endsWith("is");
  return keep || !word.endsWith("s") ? word : word.slice(0, -1);
}

function expand(word: string): readonly string[] {
  return WORD_RULES.get(word) ?? WORD_RULES.get(singular(word)) ?? [singular(word)];
}

function joinPhrases(words: readonly string[]): string[] {
  const out: string[] = [];
  let at = 0;
  while (at < words.length) {
    const rule = PHRASE_RULES.find(([from]) => from.every((word, offset) => words[at + offset] === word));
    if (rule === undefined) {
      out.push(words[at] ?? "");
      at += 1;
    } else {
      out.push(...rule[1]);
      at += rule[0].length;
    }
  }
  return out;
}

/** Lowercase canonical words: "DB Skullcrushers (EZ Bar) ∈ SS1" → ["dumbbell", "skull", "crusher", "ez"]. */
export function nameWords(name: string): string[] {
  const raw = name
    .toLowerCase()
    .replaceAll(/['’]/g, "")
    .split(/[^a-z0-9]+/)
    .filter(Boolean);
  return joinPhrases(raw.flatMap(expand)).filter((word) => !FILLER.has(word) && !/^ss\d*$/.test(word));
}

/** The gear words of a catalog equipment list, each once: ["ez_bar", "bench"] → ["ez"]. */
export function equipmentGear(equipment: readonly string[]): string[] {
  const words = equipment.flatMap((item) => nameWords(item.replaceAll("_", " ")));
  return [...new Set(words.filter((word) => GEAR.has(word)))];
}
