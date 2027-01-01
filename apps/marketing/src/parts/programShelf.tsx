import type { Program } from "./catalog.ts";
import { ProgramCard } from "./programCard.tsx";
import shelf from "./shelf.module.css";

/** Programs side by side, a poster each, that open their own pages. */
export function ProgramShelf({ programs }: { readonly programs: readonly Program[] }) {
  return (
    <ul className={shelf.shelf}>
      {programs.map((program) => (
        <ProgramCard key={program.id} program={program} />
      ))}
    </ul>
  );
}
