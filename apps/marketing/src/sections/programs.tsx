import Link from "next/link";
import { exerciseOf, PROGRAMS } from "../parts/catalog.ts";
import type { Day, Program, Version } from "../parts/catalog.ts";
import type { Drawing } from "../parts/drawings.ts";
import { ProgramFinder } from "../parts/programFinder.tsx";
import type { FoundWeek, Want } from "../parts/programFinder.tsx";
import { ProgramShelf } from "../parts/programShelf.tsx";
import { Section } from "../parts/section.tsx";
import { dayNames } from "../parts/weekdays.ts";
import findLand from "../pictures/findLand.webp";
import findLandNarrow from "../pictures/findLandNarrow.webp";
import wantGlutes from "../pictures/wantGlutes.avif";
import wantMuscle from "../pictures/wantMuscle.avif";
import wantStrength from "../pictures/wantStrength.avif";
import wantUpper from "../pictures/wantUpper.avif";
import styles from "./programs.module.css";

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

/** The days a week that every answer has a program for. */
const DAYS = [2, 3, 4, 5] as const;
const LIFTS_SHOWN = 3;

function programOf(id: string): Program {
  const program = PROGRAMS.find((one) => one.id === id);
  if (program === undefined) {
    throw new Error(`programs.json has no "${id}".`);
  }
  return program;
}

/** The first lift no earlier day stands for, so the week doesn't show one twice. */
function pictures(days: readonly Day[]): string[] {
  const used = new Set<string>();
  return days.map(({ lifts }) => {
    const id = (lifts.find(({ exercise }) => !used.has(exercise)) ?? lifts[0])?.exercise ?? "";
    used.add(id);
    return id;
  });
}

function weekOf(program: Program, version: Version): FoundWeek {
  const standing = pictures(version.days);
  const weekdays = dayNames(program, version);
  return {
    program: program.name,
    days: version.days.map(({ name, lifts }, place) => ({
      day: (weekdays[place] ?? "").slice(0, 3),
      name,
      picture: standing[place] ?? "",
      lifts: lifts.slice(0, LIFTS_SHOWN).map(({ exercise, sets, reps }) => ({
        name: exerciseOf(exercise).name,
        sets: `${sets} × ${reps.min}–${reps.max}`,
      })),
      more: Math.max(0, lifts.length - LIFTS_SHOWN),
    })),
  };
}

/** The app's own answers: the same program it would pick for each number of days. */
function want(name: string, picture: Drawing, id: string): Want {
  const weeks = DAYS.map((days) => {
    const version = programOf(id).versions.find((one) => one.days.length === days);
    const program = version === undefined ? programOf("two-days-a-week") : programOf(id);
    const [first] = program.versions;
    return [days, weekOf(program, version ?? first ?? { days: [] })] as const;
  });
  return { name, picture, weeks: Object.fromEntries(weeks) };
}

const WANTS = [
  want("Muscle all over", wantMuscle, "muscle-all-over"),
  want("Stronger big lifts", wantStrength, "stronger-big-lifts"),
  want("Glutes and legs", wantGlutes, "glutes-and-legs-first"),
  want("Bigger upper body", wantUpper, "bigger-upper-body"),
];

const land = (
  <picture>
    <source media="(width >= 900px)" srcSet={findLand.src} width={findLand.width} height={findLand.height} />
    <img
      src={findLandNarrow.src}
      width={findLandNarrow.width}
      height={findLandNarrow.height}
      alt=""
      className={styles.land}
      loading="lazy"
      decoding="async"
    />
  </picture>
);

export function Programs() {
  return (
    <Section
      id="programs"
      title="Get a program that fits you."
      rest="Say what you want and how many days you have. Your week is ready."
      wide={<ProgramShelf programs={shown} />}
    >
      <ProgramFinder wants={WANTS} days={DAYS} start={4} land={land} />
      <h3 className={styles.all}>
        Or pick one yourself.{" "}
        <Link href="/programs" prefetch={false}>
          {`See all ${PROGRAMS.length}`}
        </Link>
      </h3>
    </Section>
  );
}
