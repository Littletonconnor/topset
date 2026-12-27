// A runner's fastest mile inside a run, comparable whether their phone kept
// a split every mile or every kilometre.
import { METRES_PER_RUN_UNIT } from "./runRecords.ts";
import type { RunInput, RunSplit } from "./runRecords.ts";

const MILE_M = METRES_PER_RUN_UNIT.mi;
/** GPS rarely lands on a whole mile, so this close counts as one. */
const NEARLY = 0.99;

type Stretch = Pick<RunSplit, "metres" | "seconds">;

const paceOf = ({ metres, seconds }: Stretch) =>
  metres >= MILE_M * NEARLY && seconds > 0 ? (seconds / metres) * MILE_M : null;

/** The shortest stretch of splits from `first` on that covers a mile. */
function stretchFrom(splits: readonly RunSplit[], first: number): Stretch {
  const stretch = { metres: 0, seconds: 0 };
  for (const split of splits.slice(first)) {
    if (stretch.metres >= MILE_M * NEARLY) {
      break;
    }
    stretch.metres += split.metres;
    stretch.seconds += split.seconds;
  }
  return stretch;
}

/** Whole seconds for the fastest mile in any of the runs; null when none is a mile long. */
export function fastestMile(runs: readonly RunInput[]): number | null {
  const paces = runs.flatMap((run) => {
    const whole = { metres: run.metres, seconds: run.seconds ?? 0 };
    return [whole, ...run.splits.map((_, i) => stretchFrom(run.splits, i))].flatMap((each) => paceOf(each) ?? []);
  });
  return paces.length === 0 ? null : Math.round(Math.min(...paces));
}
