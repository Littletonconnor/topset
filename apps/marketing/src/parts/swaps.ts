// What to do when a lift's bench or machine is taken: other lifts for the same muscles that the program doesn't
// already have, with the equipment it is written for.
import { exerciseOf, swapsFor } from "./catalog.ts";
import type { Program } from "./catalog.ts";
import { inSentence } from "./words.ts";

/** Equipment a program may name. Anything else a lift lists, such as a rope handle, comes with these. */
const KIT = new Set([
  "band",
  "barbell",
  "bench",
  "cable",
  "dumbbell",
  "kettlebell",
  "machine",
  "pullup_bar",
  "squat_rack",
]);
const SAME_AS: Readonly<Record<string, string>> = {
  incline_bench: "bench",
  plate_loaded_machine: "machine",
  smith_machine: "machine",
};

function canDo(id: string, kit: readonly string[] | undefined): boolean {
  if (kit === undefined) {
    return true;
  }
  const needed = exerciseOf(id).equipment.map((item) => SAME_AS[item] ?? item);
  return needed.every((item) => !KIT.has(item) || kit.includes(item));
}

/** Up to two, named inside a sentence. */
export function swapNames(id: string, { kit, versions }: Program): string[] {
  const own = new Set(versions.flatMap(({ days }) => days.flatMap(({ lifts }) => lifts.map((lift) => lift.exercise))));
  return swapsFor(id)
    .filter((swap) => !own.has(swap) && canDo(swap, kit))
    .slice(0, 2)
    .map((swap) => inSentence(exerciseOf(swap).name));
}
