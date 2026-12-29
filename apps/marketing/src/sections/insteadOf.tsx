import { exerciseOf, reasonFor, swapsFor } from "../parts/catalog.ts";
import { drawingOf } from "../parts/drawings.ts";
import type { LiftPage } from "../parts/liftPages.ts";
import { Picture } from "../parts/picture.tsx";
import { Section } from "../parts/section.tsx";
import text from "../parts/text.module.css";
import styles from "./insteadOf.module.css";

/** Four lifts to do when this one's bar or machine is taken. */
export function InsteadOf({ lift, tone }: { readonly lift: LiftPage; readonly tone: "white" | "gray" }) {
  return (
    <Section tone={tone} topic={lift.taken} title="Do one of these instead." rest="They train the same muscles.">
      <ul className={`${styles.swaps} ${tone === "gray" ? styles.onGray : ""}`}>
        {swapsFor(lift.exercise)
          .slice(0, 4)
          .map((id) => (
            <li key={id} className={styles.swap}>
              <Picture src={drawingOf(id)} alt="" className={styles.drawing} />
              <div>
                <h3 className={styles.name}>{exerciseOf(id).name}</h3>
                <p className={text.soft}>{reasonFor(id)}</p>
              </div>
            </li>
          ))}
      </ul>
    </Section>
  );
}
