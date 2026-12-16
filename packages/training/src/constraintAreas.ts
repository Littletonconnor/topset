// The body areas a lifter's constraints name ("left shoulder, no overhead
// pressing") and the movement patterns that load each. Constraints are the
// lifter's own words, so an area is found by the words in them; anything
// without a match is left to the lifter and their AI.

export interface ConstraintArea {
  /** Lower-case pieces of words that name the area. */
  readonly words: readonly string[];
  readonly patterns: readonly string[];
  /** "overhead pressing", for the program check's ok note. */
  readonly label: string;
}

export const CONSTRAINT_AREAS: readonly ConstraintArea[] = [
  {
    words: ["shoulder", "delt", "rotator"],
    patterns: ["vertical_push", "upright_row", "dip", "olympic"],
    label: "overhead pressing, dips or upright rows",
  },
  {
    words: ["knee", "patell", "acl", "menisc"],
    patterns: ["squat", "lunge", "knee_extension"],
    label: "squats, lunges or leg extensions",
  },
  {
    words: ["low back", "lower back", "lumbar", "spine", "disc"],
    patterns: ["hinge", "olympic"],
    label: "hinges or Olympic lifts",
  },
  { words: ["elbow", "tricep"], patterns: ["elbow_extension", "dip"], label: "elbow extensions or dips" },
  { words: ["wrist", "forearm"], patterns: ["wrist", "grip"], label: "wrist or grip work" },
  {
    words: ["hip", "groin"],
    patterns: ["hip_adduction", "hip_abduction", "lunge"],
    label: "hip adduction, abduction or lunges",
  },
  { words: ["neck"], patterns: ["neck", "shrug"], label: "neck work or shrugs" },
];

export interface ConstraintText {
  readonly area: string;
  readonly note: string;
}

/** The first area a constraint's words name, or undefined. */
export function constraintArea(constraint: ConstraintText): ConstraintArea | undefined {
  const text = `${constraint.area} ${constraint.note}`.toLowerCase();
  return CONSTRAINT_AREAS.find((area) => area.words.some((word) => text.includes(word)));
}

/** Every movement pattern the lifter's constraints point away from, sorted. */
export function avoidedPatterns(constraints: readonly ConstraintText[]): string[] {
  const patterns = constraints.flatMap((constraint) => constraintArea(constraint)?.patterns ?? []);
  return [...new Set(patterns)].toSorted();
}
