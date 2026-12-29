// What each program's page says beyond the program itself: the words people search for, and two answers of its own.
import { PROGRAMS } from "./catalog.ts";
import type { Program, Version } from "./catalog.ts";
import words from "./programWords.json" with { type: "json" };

interface ProgramWords {
  /** The page's heading: what someone types to find it. */
  readonly search: string;
  readonly lead: string;
  /** The days a week it opens on. */
  readonly days: number;
  readonly questions: readonly { readonly ask: string; readonly answer: string }[];
  /** The lift that shows how weight goes up, when the first one would show it badly. */
  readonly example?: string;
  /** What comes after the top of the reps, for a program with no small steps in weight. */
  readonly harder?: string;
}

export interface ProgramPage extends ProgramWords {
  readonly program: Program;
  /** The version the page opens on. */
  readonly version: Version;
}

const WORDS: Readonly<Record<string, ProgramWords>> = words;

export function programPage(id: string): ProgramPage {
  const program = PROGRAMS.find((one) => one.id === id);
  const said = WORDS[id];
  const version = program?.versions.find(({ days }) => days.length === said?.days);
  if (program === undefined || said === undefined || version === undefined) {
    throw new Error(`programWords.json and programs.json don't agree on "${id}".`);
  }
  return { ...said, program, version };
}

/** Every other program, the ones from the same shelf first. */
export function otherPrograms({ id, shelf }: Program): Program[] {
  const others = PROGRAMS.filter((one) => one.id !== id);
  return [...others.filter((one) => one.shelf === shelf), ...others.filter((one) => one.shelf !== shelf)];
}
