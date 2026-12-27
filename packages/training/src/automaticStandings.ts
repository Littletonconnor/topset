// Where everyone stands in a challenge that starts itself every week or month:
// places while it runs, who won it, and who won the most weeks of a month.
// Someone who didn't train is left out, never last.

export interface Entrant {
  /** Trained at least once in the period. */
  readonly trained: boolean;
  /** The more the better; 0 for someone with nothing that counts yet. */
  readonly rank: number;
}

/** Everyone's place, 1 for the best; those level share one. Null for someone who hasn't trained. */
export function placesOf(entrants: readonly Entrant[]): (number | null)[] {
  const ranks = entrants.filter((each) => each.trained).map((each) => each.rank);
  return entrants.map(({ trained, rank }) => (trained ? 1 + ranks.filter((other) => other > rank).length : null));
}

/** Who won, everyone level at the top together; null when fewer than two trained or nobody did what counts. */
export function winnersOf(entrants: readonly Entrant[]): boolean[] | null {
  const there = entrants.filter((each) => each.trained);
  const top = Math.max(0, ...there.map((each) => each.rank));
  return there.length < 2 || top === 0 ? null : entrants.map(({ trained, rank }) => trained && rank === top);
}
