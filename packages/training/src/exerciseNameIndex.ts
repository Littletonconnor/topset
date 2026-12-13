// Finds the exercise another app's name means. A name splits into the movement
// ("overhead triceps extension") and its gear ("rope"); a candidate must have
// every movement word, and its gear decides between the variants. Scores are
// whole numbers so the Swift port ranks exactly the same way.
import { equipmentGear, GEAR, nameWords, POSTURE, SOFT } from "./exerciseNames.ts";

export interface NamedExercise {
  readonly name: string;
  readonly aliases: readonly string[];
  readonly equipment: readonly string[];
}

export interface NameMatch<Row> {
  readonly row: Row;
  /** Higher is closer; 1000 and up is the same words as a name or alias. */
  readonly score: number;
  /** Whether the gear and every movement word agree, so only a close runner-up makes it a guess. */
  readonly agrees: boolean;
}

/** Score for the very words of a name or alias, in any order. */
export const EXACT = 1000;
/** A best match this far ahead of the next, with nothing against it, needs no review. */
export const CLEAR_LEAD = 3;

interface Phrase {
  readonly key: string;
  readonly core: ReadonlySet<string>;
  readonly gear: ReadonlySet<string>;
}

interface Scored {
  readonly score: number;
  readonly agrees: boolean;
}

interface Entry {
  readonly phrases: readonly Phrase[];
  readonly gear: ReadonlySet<string>;
  /** Every movement word of the name and its aliases. */
  readonly core: ReadonlySet<string>;
  /** Where the body is, as the exercise's own name says. */
  readonly posture: readonly string[];
}

function phraseOf(words: readonly string[]): Phrase {
  const unique = [...new Set(words)];
  return {
    key: unique.toSorted().join(" "),
    core: new Set(unique.filter((word) => !GEAR.has(word))),
    gear: new Set(unique.filter((word) => GEAR.has(word))),
  };
}

const count = <T>(items: Iterable<T>, test: (item: T) => boolean): number => {
  let total = 0;
  for (const item of items) {
    total += test(item) ? 1 : 0;
  }
  return total;
};

/** How close one phrase of a candidate is to the query, or null when a movement word is missing. */
function phraseScore(query: Phrase, phrase: Phrase, entry: Entry): Scored | null {
  const hard = [...query.core].filter((word) => !SOFT.has(word));
  const missingHard = count(hard, (word) => !entry.core.has(word));
  if (missingHard > (hard.length >= 3 ? 1 : 0)) {
    return null;
  }
  const missingSoft = count(query.core, (word) => SOFT.has(word) && !entry.core.has(word));
  const extraCore = count(phrase.core, (word) => !query.core.has(word));
  const elsewhere = count(hard, (word) => entry.core.has(word) && !phrase.core.has(word));
  const extraGear = count(phrase.gear, (word) => !query.gear.has(word));
  const hits = count(query.gear, (word) => entry.gear.has(word));
  const misses = query.gear.size - hits;
  const saysPosture = [...query.core].some((word) => POSTURE.has(word));
  const conflicts = saysPosture ? count(entry.posture, (word) => !query.core.has(word)) : 0;
  const exact = phrase.key === query.key ? EXACT : 0;
  return {
    score:
      exact +
      10 * hits -
      10 * misses -
      10 * conflicts -
      8 * missingHard -
      3 * missingSoft -
      3 * extraCore -
      2 * elsewhere -
      extraGear,
    agrees: missingHard === 0 && extraCore === 0 && misses === 0 && conflicts === 0,
  };
}

/** A list of exercises read once, then ranked against any name. */
export class NameIndex<Row extends NamedExercise> {
  private readonly entries: readonly (Entry & { readonly row: Row })[];

  constructor(rows: readonly Row[]) {
    this.entries = rows.map((row) => {
      const phrases = [row.name, ...row.aliases].map((name) => phraseOf(nameWords(name)));
      const gear = new Set([...equipmentGear(row.equipment), ...phrases.flatMap((phrase) => [...phrase.gear])]);
      const posture = [...(phrases[0]?.core ?? [])].filter((word) => POSTURE.has(word));
      const core = new Set(phrases.flatMap((phrase) => [...phrase.core]));
      return { row, phrases, gear, core, posture };
    });
  }

  /** Every row with all the name's movement words, best first; ties keep the list's order. */
  rank(name: string): NameMatch<Row>[] {
    const query = phraseOf(nameWords(name));
    if (query.core.size === 0) {
      return [];
    }
    const found: (NameMatch<Row> & { readonly index: number })[] = [];
    for (const [index, entry] of this.entries.entries()) {
      let best: Scored | null = null;
      for (const phrase of entry.phrases) {
        const scored = phraseScore(query, phrase, entry);
        best = scored !== null && (best === null || scored.score > best.score) ? scored : best;
      }
      if (best !== null) {
        found.push({ row: entry.row, index, ...best });
      }
    }
    return found
      .toSorted((a, b) => b.score - a.score || a.index - b.index)
      .map(({ row, score, agrees }) => ({ row, score, agrees }));
  }
}

/** Whether the best match is sure: same words as a name or alias, or agreeing and clearly ahead. */
export function isClear<Row>(ranked: readonly NameMatch<Row>[]): boolean {
  const [best, next] = ranked;
  if (best === undefined) {
    return false;
  }
  const lead = next === undefined ? Number.POSITIVE_INFINITY : best.score - next.score;
  return (best.score >= EXACT && lead > 0) || (best.agrees && lead >= CLEAR_LEAD);
}
