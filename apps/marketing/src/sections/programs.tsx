import { PROGRAMS } from "../parts/catalog.ts";
import { ProgramShelf } from "../parts/programShelf.tsx";
import { Section } from "../parts/section.tsx";

/** One of each kind. Each one's page has all the others on its shelf. */
const SHOWN = [
  "first-barbell-lifts",
  "bigger-bench",
  "first-full-body",
  "stronger-big-lifts",
  "first-pull-up",
  "push-pull-legs",
  "just-kettlebells",
  "dumbbells-and-a-bench",
  "stronger-runner",
  "two-days-a-week",
];

const shown = SHOWN.flatMap((id) => PROGRAMS.filter((program) => program.id === id));

export function Programs() {
  return (
    <Section
      id="programs"
      topic="Programs"
      title={`${PROGRAMS.length} programs, ready to start.`}
      rest="Or build your own, set by set."
      wide={<ProgramShelf programs={shown} on="white" />}
    />
  );
}
