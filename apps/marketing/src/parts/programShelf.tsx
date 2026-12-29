import Link from "next/link";
import type { Program } from "./catalog.ts";
import { sceneOf } from "./drawings.ts";
import { Picture } from "./picture.tsx";
import styles from "./programShelf.module.css";
import shelf from "./shelf.module.css";
import text from "./text.module.css";
import { daysText } from "./words.ts";

interface ProgramShelfProps {
  readonly programs: readonly Program[];
  /** What the section behind it is, so the cards stand out from it. */
  readonly on: "white" | "gray";
}

/** Programs side by side, each a link to its page. */
export function ProgramShelf({ programs, on }: ProgramShelfProps) {
  return (
    <ul className={shelf.shelf}>
      {programs.map((program) => (
        <li key={program.id} className={`${styles.program} ${on === "gray" ? styles.onGray : ""}`}>
          <Link href={`/programs/${program.id}`} prefetch={false}>
            <Picture src={sceneOf(program.picture)} alt="" className={styles.scene} />
            <div className={styles.words}>
              <h3>{program.name}</h3>
              <p className={text.soft}>{daysText(program)}</p>
            </div>
          </Link>
        </li>
      ))}
    </ul>
  );
}
