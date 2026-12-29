import Link from "next/link";
import { PROGRAMS } from "./catalog.ts";
import type { Program } from "./catalog.ts";
import { posterOf } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./programShelf.module.css";
import shelf from "./shelf.module.css";
import { daysText } from "./words.ts";

/** The time of day each program's poster is drawn at, in the order of programs.json. */
const TIMES = ["night", "day", "dusk"] as const;

const timeOf = (program: Program): (typeof TIMES)[number] => TIMES[PROGRAMS.indexOf(program) % TIMES.length] ?? "day";

/** Programs side by side, a poster each, that open their own pages. */
export function ProgramShelf({ programs }: { readonly programs: readonly Program[] }) {
  return (
    <ul className={shelf.shelf}>
      {programs.map((program) => (
        <li key={program.id} className={`${styles.program} ${styles[timeOf(program)]}`}>
          <Link href={`/programs/${program.id}`} prefetch={false}>
            <Picture src={posterOf(program.id)} alt="" className={styles.poster} />
            <h3>{program.name}</h3>
            <p>{daysText(program)}</p>
          </Link>
        </li>
      ))}
    </ul>
  );
}
