// First to a number: push-ups added a few at a time, or miles walked and run.
// Whoever gets there first wins; when nobody does by the end, the most wins.

/** One go or one outing, and when it was done. */
export interface Step {
  /** An ISO instant. */
  readonly at: string;
  readonly amount: number;
}

export interface FirstTo {
  readonly total: number;
  /** When they got there; null while they are on their way. */
  readonly reached_at: string | null;
}

/** How far someone has got, whatever order their goes arrived in. */
export function towards(target: number, steps: readonly Step[]): FirstTo {
  let total = 0;
  let reachedAt: string | null = null;
  for (const step of steps.toSorted((a, b) => a.at.localeCompare(b.at))) {
    total += step.amount;
    reachedAt ??= total >= target ? step.at : null;
  }
  return { total, reached_at: reachedAt };
}

/** What places are decided on: getting there beats any total, and earlier beats later. */
export const firstToRank = ({ total, reached_at: at }: FirstTo): number =>
  at === null ? total : 1e15 - Date.parse(at);
