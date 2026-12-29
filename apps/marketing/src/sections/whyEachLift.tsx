import { exerciseOf, reasonFor } from "../parts/catalog.ts";
import type { Program } from "../parts/catalog.ts";
import { drawingOf } from "../parts/drawings.ts";
import { Picture } from "../parts/picture.tsx";
import type { ProgramPage } from "../parts/programPages.ts";
import { Section } from "../parts/section.tsx";
import { swapNames } from "../parts/swaps.ts";
import text from "../parts/text.module.css";
import { ForDays } from "../parts/weekChoice.tsx";
import styles from "./whyEachLift.module.css";

/** Each lift in the program once, with the numbers of days whose week has it. The version it opens on sets the order. */
function liftsOf({ program, version }: ProgramPage): Map<string, number[]> {
  const found = new Map<string, number[]>();
  for (const { days } of [version, ...program.versions.filter((one) => one !== version)]) {
    for (const id of new Set(days.flatMap(({ lifts }) => lifts.map(({ exercise }) => exercise)))) {
      found.set(id, [...(found.get(id) ?? []), days.length]);
    }
  }
  return found;
}

function Lift({ id, program }: { readonly id: string; readonly program: Program }) {
  const [first, second] = swapNames(id, program);
  return (
    <div className={styles.lift}>
      <Picture src={drawingOf(id)} alt="" className={styles.drawing} />
      <div>
        <h3 className={styles.name}>{exerciseOf(id).name}</h3>
        <p className={text.soft}>{reasonFor(id)}</p>
        {first !== undefined && (
          <p>
            <span className={text.soft}>Or</span> {first}
            {second !== undefined && (
              <>
                {" "}
                <span className={text.soft}>or</span> {second}
              </>
            )}
          </p>
        )}
      </div>
    </div>
  );
}

/** Why the program has each of its lifts, and what to do when one is taken. */
export function WhyEachLift({ page }: { readonly page: ProgramPage }) {
  return (
    <Section tone="gray" topic="The lifts" title="Why each one is here." rest="And what to do if it’s taken.">
      <div className={styles.lifts}>
        {[...liftsOf(page)].map(([id, days]) => (
          <ForDays key={id} days={days}>
            <Lift id={id} program={page.program} />
          </ForDays>
        ))}
      </div>
    </Section>
  );
}
