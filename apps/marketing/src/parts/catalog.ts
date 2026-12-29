// The programs, lifts and coaching the pages show: the same files the app reads, checked against their contract.
// Only server components import this, so none of it is sent to a visitor's browser.
import exerciseFile from "@topset/catalog/exercises.json" with { type: "json" };
import guideFile from "@topset/catalog/guides.json" with { type: "json" };
import programFile from "@topset/catalog/programs.json" with { type: "json" };
import { CatalogExercise } from "@topset/schema/exercise.ts";
import { LiftGuides } from "@topset/schema/liftGuide.ts";
import { ReadyPrograms } from "@topset/schema/readyProgram.ts";

const ready = ReadyPrograms.parse(programFile);
const guides = LiftGuides.parse(guideFile);

export const PROGRAMS = ready.programs;
export type Program = (typeof PROGRAMS)[number];
export type Version = Program["versions"][number];
export type Day = Version["days"][number];
export type ProgramLift = Day["lifts"][number];

const EXERCISES = new Map(
  exerciseFile.exercises
    .filter(({ id }) => id in ready.lifts)
    .map((row) => {
      const exercise = CatalogExercise.parse(row);
      return [String(exercise.id), exercise] as const;
    }),
);

/** A lift by its id. An id the programs don't know stops the build. */
export function exerciseOf(id: string): CatalogExercise {
  const exercise = EXERCISES.get(id);
  if (exercise === undefined) {
    throw new Error(`programs.json has no lift "${id}".`);
  }
  return exercise;
}

/** Why a program has a lift, in a sentence. */
export const reasonFor = (id: string): string => ready.lifts[id]?.why ?? "";

/** What to do instead of a lift, best first. */
export const swapsFor = (id: string): readonly string[] => ready.lifts[id]?.swaps ?? [];

/** How to do a lift: a cue for each point of the rep, then what to change when something feels off. */
export function guideFor(id: string): (typeof guides.guides)[string] {
  const guide = guides.guides[guides.lifts[id] ?? ""];
  if (guide === undefined) {
    throw new Error(`guides.json has no guide for "${id}".`);
  }
  return guide;
}
