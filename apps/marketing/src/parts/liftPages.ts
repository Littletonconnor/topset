// The lifts people look up most, each with a page of its own.
import type { Range } from "@topset/training/types.ts";
import type { WeightUnit } from "@topset/training/units.ts";
import { exerciseOf, PROGRAMS } from "./catalog.ts";
import type { Program } from "./catalog.ts";
import words from "./liftWords.json" with { type: "json" };

interface LiftWords {
  readonly exercise: string;
  /** What lifters call it. */
  readonly short: string;
  /** The page's heading. */
  readonly search: string;
  readonly how: string;
  /** Rep ranges to pick from, as [fewest, most], and the one it opens on. */
  readonly aims: readonly (readonly number[])[];
  readonly aim: number;
  /** The weight it opens on. */
  readonly start: Readonly<Record<WeightUnit, number>>;
  /** Only for a lift with strength levels. */
  readonly standards?: string;
  readonly taken: string;
  readonly want: string;
  readonly programs: readonly string[];
}

export interface LiftPage extends Omit<LiftWords, "aims" | "programs"> {
  readonly slug: string;
  readonly aims: readonly Range[];
  readonly programs: readonly Program[];
}

const WORDS: Readonly<Record<string, LiftWords>> = words;

export const LIFT_LINKS = Object.entries(WORDS).map(([slug, { short }]) => ({ slug, name: short }));

function programOf(id: string, exercise: string): Program {
  const program = PROGRAMS.find((one) => one.id === id);
  const has = program?.versions.some(({ days }) =>
    days.some(({ lifts }) => lifts.some((l) => l.exercise === exercise)),
  );
  if (program === undefined || has !== true) {
    throw new Error(`liftWords.json sends "${exercise}" to "${id}", which doesn't have it.`);
  }
  return program;
}

export function liftPage(slug: string): LiftPage {
  const said = WORDS[slug];
  if (said === undefined) {
    throw new Error(`liftWords.json has no lift "${slug}".`);
  }
  exerciseOf(said.exercise);
  return {
    ...said,
    slug,
    aims: said.aims.map(([min = 0, max = 0]) => ({ min, max })),
    programs: said.programs.map((id) => programOf(id, said.exercise)),
  };
}
