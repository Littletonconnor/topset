// What every read starts from: the athlete, their local today, and the
// envelope fields each result carries (as_of, tz, caveats, next_cursor).
import type { Athlete } from "@topset/schema/athlete.ts";
import { getAthlete } from "./athletes.ts";
import type { Caller, Deps } from "./caller.ts";
import { localDate } from "./periods.ts";

export interface ReadContext {
  readonly athlete: Athlete;
  /** The athlete's local date now. */
  readonly today: string;
  readonly asOf: string;
}

export async function readContext(deps: Deps, caller: Caller): Promise<ReadContext> {
  const athlete = await getAthlete(deps, caller);
  // Sign-in already found this athlete; a miss here means the account was deleted mid-request.
  if (athlete === null) {
    throw new Error(`Athlete ${caller.athleteId} not found`);
  }
  const now = deps.now();
  return { athlete, today: localDate(now, athlete.tz), asOf: now.toISOString() };
}

/** The fields every read result shares. */
export function envelope(
  context: ReadContext,
  fields: { headline: string; caveats?: readonly string[]; nextCursor?: string | null },
) {
  return {
    as_of: context.asOf,
    tz: context.athlete.tz,
    headline: fields.headline,
    caveats: [...(fields.caveats ?? [])],
    next_cursor: fields.nextCursor ?? null,
  };
}
