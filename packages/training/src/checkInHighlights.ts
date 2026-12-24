// What a weekly check-in leads with. Eight rules, in a fixed order: the four
// that can change the program first, then what happened. The check-in shows
// the top three the lifter has not seen; one seen last week comes back only
// when its key changed, so each key carries the value that moves. Highlights
// carry ids and numbers, never words: the phone writes them in the lifter's
// unit. Worked in the same order in Swift.
import type { GoalSet } from "./blockGoals.ts";
import { VOLUME_STEP } from "./blockVolume.ts";
import type { CheckInInput } from "./checkInInput.ts";
import type { MuscleGroup } from "./muscles.ts";
import { GROUP_TARGETS } from "./periodVolume.ts";

/** The check-in shows at most this many highlights; the rest are one tap away. */
export const TOP_HIGHLIGHTS = 3;
/** A goal behind this many check-ins in a row asks for a decision. */
export const BEHIND_CHECK_INS = 2;
/** Same weights rated at least this much harder, on average, is a harder week. */
export const HARDER_RPE = 1;
/** Lifts that must agree before ratings count as harder across the week. */
export const HARDER_LIFTS = 2;
/** Short weeks in a row before a check-in offers another week. */
export const SHORT_WEEKS_FOR_EXTRA = 2;
/** A goal reached with at least this many weeks left offers a higher one. */
export const EARLY_WEEKS_LEFT = 2;

export type HighlightKind =
  | "goal_behind"
  | "muscle_add"
  | "ratings_harder"
  | "muscle_remove"
  | "stalled"
  | "short_week"
  | "record"
  | "goal_reached_early";

export type HighlightAction = "goal_help" | "change_sets" | "lighter_week" | "add_week" | "raise_goal";

export interface Highlight {
  readonly kind: HighlightKind;
  readonly key: string;
  readonly exercise_id: string | null;
  readonly group: MuscleGroup | null;
  /** The set it is about: a goal, a record, or a stall's next set. */
  readonly set: GoalSet | null;
  /** Sets a week now and suggested, for a muscle. */
  readonly from: number | null;
  readonly to: number | null;
  /** Weeks behind, or the share of planned days done as days. */
  readonly count: number | null;
  readonly action: HighlightAction | null;
  readonly seen: boolean;
}

export interface CheckInHighlights {
  /** Every highlight, in rule order. */
  readonly all: readonly Highlight[];
  /** The first three the lifter has not seen. */
  readonly top: readonly Highlight[];
}

const EMPTY = { exercise_id: null, group: null, set: null, from: null, to: null, count: null, action: null } as const;

/** A highlight's own fields; the rest start empty. */
type Draft = Pick<Highlight, "kind" | "key"> & Partial<Omit<Highlight, "kind" | "key" | "seen">>;

function setKey(set: GoalSet): string {
  return `${set.load_lb}x${set.reps}`;
}

function goalHighlights(input: CheckInInput): { behind: Draft[]; early: Draft[] } {
  const behind: Draft[] = [];
  const early: Draft[] = [];
  for (const g of input.goals) {
    if (g.status === "behind" && g.behind_check_ins >= BEHIND_CHECK_INS) {
      const key = `goal_behind:${g.exercise_id}:${g.weeks_behind}`;
      const count = g.weeks_behind;
      behind.push({ kind: "goal_behind", key, exercise_id: g.exercise_id, set: g.goal, count, action: "goal_help" });
    }
    if (g.status === "reached" && input.weeks_left >= EARLY_WEEKS_LEFT) {
      const key = `goal_reached_early:${g.exercise_id}:${setKey(g.goal)}`;
      const raise = g.projected !== null && g.projected.load_lb > g.goal.load_lb ? "raise_goal" : null;
      early.push({ kind: "goal_reached_early", key, exercise_id: g.exercise_id, set: g.goal, action: raise });
    }
  }
  return { behind, early };
}

function muscleHighlights(input: CheckInInput, answer: "add" | "remove"): Draft[] {
  return input.muscles.flatMap((m): Draft[] => {
    if (m.answer !== answer) {
      return [];
    }
    const band = GROUP_TARGETS[m.group];
    const to = answer === "add" ? Math.min(m.sets + VOLUME_STEP, band.max) : Math.max(m.sets - VOLUME_STEP, band.min);
    // Already past that end of the band: the clamp would turn the change around.
    if (answer === "add" ? to <= m.sets : to >= m.sets) {
      return [];
    }
    const kind = answer === "add" ? "muscle_add" : "muscle_remove";
    const key = `${kind}:${m.group}:${m.sets}`;
    return [{ kind, key, group: m.group, from: m.sets, to, action: "change_sets" }];
  });
}

function ratingsHighlight(input: CheckInInput): Draft[] {
  const shifts = input.rating_shifts;
  if (shifts.length < HARDER_LIFTS) {
    return [];
  }
  const mean = shifts.reduce((sum, s) => sum + s, 0) / shifts.length;
  if (mean < HARDER_RPE || shifts.filter((s) => s > 0).length < HARDER_LIFTS) {
    return [];
  }
  const rounded = Math.round(mean);
  const action = input.weeks_left > 0 ? "lighter_week" : null;
  return [{ kind: "ratings_harder", key: `ratings_harder:${rounded}`, count: rounded, action }];
}

function shortWeek(input: CheckInInput): Draft[] {
  if (input.days_planned <= 0 || input.days_done >= input.days_planned) {
    return [];
  }
  const extra = input.short_weeks >= SHORT_WEEKS_FOR_EXTRA && input.weeks_left > 0 ? "add_week" : null;
  const key = `short_week:${input.short_weeks}:${input.days_done}`;
  return [{ kind: "short_week", key, count: input.days_done, action: extra }];
}

/** The check-in's highlights, in rule order, and the top three not yet seen. */
export function checkInHighlights(input: CheckInInput): CheckInHighlights {
  const goals = goalHighlights(input);
  const drafts: Draft[] = [
    ...goals.behind,
    ...muscleHighlights(input, "add"),
    ...ratingsHighlight(input),
    ...muscleHighlights(input, "remove"),
    ...input.stalls.map((s): Draft => ({
      kind: "stalled",
      key: `stalled:${s.exercise_id}:${setKey(s.next)}`,
      exercise_id: s.exercise_id,
      set: s.next,
    })),
    ...shortWeek(input),
    ...input.records.map((r): Draft => {
      const set = { load_lb: r.load_lb, reps: r.reps };
      return { kind: "record", key: `record:${r.exercise_id}:${setKey(set)}`, exercise_id: r.exercise_id, set };
    }),
    ...goals.early,
  ];
  const seen = new Set(input.seen);
  const all: Highlight[] = [];
  for (const d of drafts) {
    all.push({ ...EMPTY, ...d, seen: seen.has(d.key) });
  }
  return { all, top: all.filter((h) => !h.seen).slice(0, TOP_HIGHLIGHTS) };
}
