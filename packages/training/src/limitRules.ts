// A lifter's limits ("Left shoulder", "no overhead pressing") are their own
// words, so a limit is matched by its body area to the movement patterns that
// load it. The fit check and validate_program flag each match for the lifter
// or their AI to weigh; nothing is refused on its own.

export interface LimitRule {
  readonly words: RegExp;
  readonly patterns: readonly string[];
  /** "overhead pressing, dips or upright rows", for a limit with no match. */
  readonly label: string;
}

export const LIMIT_RULES: readonly LimitRule[] = [
  {
    words: /shoulder|delt|rotator/i,
    patterns: ["vertical_push", "upright_row", "dip", "olympic"],
    label: "overhead pressing, dips or upright rows",
  },
  {
    words: /knee|patell|acl|menisc/i,
    patterns: ["squat", "lunge", "knee_extension"],
    label: "squats, lunges or leg extensions",
  },
  { words: /low(er)? back|lumbar|spine|disc/i, patterns: ["hinge", "olympic"], label: "hinges or Olympic lifts" },
  { words: /elbow|tricep/i, patterns: ["elbow_extension", "dip"], label: "elbow extensions or dips" },
  { words: /wrist|forearm/i, patterns: ["wrist", "grip"], label: "wrist or grip work" },
  {
    words: /hip|groin/i,
    patterns: ["hip_adduction", "hip_abduction", "lunge"],
    label: "hip adduction, abduction or lunges",
  },
  { words: /neck/i, patterns: ["neck", "shrug"], label: "neck work or shrugs" },
];

/** The rule for a limit, read from its area and note; undefined when none matches. */
export function limitRule(limit: { readonly area: string; readonly note: string }): LimitRule | undefined {
  return LIMIT_RULES.find((rule) => rule.words.test(`${limit.area} ${limit.note}`));
}
