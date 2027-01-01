import Link from "next/link";
import { PROGRAMS } from "./catalog.ts";
import type { Program } from "./catalog.ts";
import { posterOf } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./programCard.module.css";
import { programPage } from "./programPages.ts";
import { daysText } from "./words.ts";

/** The time of day each program's poster is drawn at, in the order of programs.json. */
const TIMES = ["night", "day", "dusk"] as const;

const timeOf = (program: Program): (typeof TIMES)[number] => TIMES[PROGRAMS.indexOf(program) % TIMES.length] ?? "day";

/** A program's poster, under the words people look for it by. It opens the program's page. */
export function ProgramCard({ program }: { readonly program: Program }) {
  return (
    <li className={`${styles.program} ${styles[timeOf(program)]}`}>
      <Link href={`/programs/${program.id}`} prefetch={false}>
        <Picture src={posterOf(program.id)} alt="" className={styles.poster} />
        <h3>{programPage(program.id).search}</h3>
        <p>{daysText(program)}</p>
      </Link>
    </li>
  );
}
