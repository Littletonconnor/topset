import { PROGRAMS } from "../parts/catalog.ts";
import type { Program } from "../parts/catalog.ts";
import { ProgramCard } from "../parts/programCard.tsx";
import { Section } from "../parts/section.tsx";
import styles from "./allPrograms.module.css";

/** The app's own shelves, in its order and words. */
const SHELVES: readonly { readonly shelf: Program["shelf"]; readonly title: string; readonly rest: string }[] = [
  { shelf: "all_over", title: "Muscle all over", rest: "Every muscle, every week." },
  { shelf: "stronger", title: "Get stronger", rest: "Squat, bench, deadlift, and your first pull-up." },
  { shelf: "one_area", title: "One area first", rest: "The muscle you want most, while the rest keeps up." },
  { shelf: "sport", title: "For your sport", rest: "Strength that fits around the training you already do." },
  { shelf: "short", title: "Short on time", rest: "Two days a week, or half an hour at a time." },
  { shelf: "at_home", title: "At home", rest: "Pick the one that matches what you own." },
];

/** Every program, a shelf at a time. */
export function AllPrograms() {
  return SHELVES.map(({ shelf, title, rest }) => (
    <Section key={shelf} id={shelf} title={title} rest={rest}>
      <ul className={styles.programs}>
        {PROGRAMS.filter((program) => program.shelf === shelf).map((program) => (
          <ProgramCard key={program.id} program={program} />
        ))}
      </ul>
    </Section>
  ));
}

/** The way to each shelf. */
export function ShelfLinks() {
  return (
    <nav className={styles.links} aria-label="Kinds of program">
      {SHELVES.map(({ shelf, title }) => (
        <a key={shelf} href={`#${shelf}`}>
          {title}
        </a>
      ))}
    </nav>
  );
}
