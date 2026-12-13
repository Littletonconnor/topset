// The voice rules for words an AI writes into the app (Voice & MCP spec):
// loads in the lifter's own unit, true RPE 6–10, no hype, emoji or exclamation marks, words in
// full, and about the lifter's training rather than the app. A reason,
// note or report that breaks one comes back as lint_failed with the spans.
import { RPE_VALUES } from "@topset/schema/primitives.ts";
import type { WeightUnit } from "@topset/schema/primitives.ts";
import { displayUnit } from "@topset/training/units.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";

export interface LintSpan {
  readonly field: string;
  readonly start: number;
  readonly end: number;
  readonly text: string;
  readonly rule:
    | "lifter_unit"
    | "hype"
    | "emoji"
    | "exclamation"
    | "rpe_range"
    | "difficulty"
    | "shorthand"
    | "app_name";
  readonly message: string;
}

const HYPE = [
  "amazing",
  "awesome",
  "beast",
  "beastly",
  "crush",
  "crushed",
  "crushing",
  "destroyed",
  "epic",
  "incredible",
  "insane",
  "killer",
  "killing it",
  "monster",
  "smash",
  "smashed",
  "smashing",
  "unstoppable",
];

type Rule = Pick<LintSpan, "rule" | "message"> & { readonly pattern: RegExp };

/** Loads in the unit the lifter reads: the other unit is flagged. */
const UNIT_RULES: Readonly<Record<WeightUnit, Rule>> = {
  lb: {
    rule: "lifter_unit",
    pattern: /\b(kgs?|kilos?|kilograms?)\b/gi,
    message: "This lifter reads pounds. Write the load in lb.",
  },
  kg: {
    rule: "lifter_unit",
    pattern: /\b(lbs?|pounds?)\b/gi,
    message: "This lifter reads kilograms. Write the load in kg.",
  },
};

const RULES: readonly Rule[] = [
  {
    rule: "hype",
    pattern: new RegExp(`\\b(${HYPE.join("|")})\\b`, "gi"),
    message: "No hype words. State the number instead.",
  },
  { rule: "emoji", pattern: /\p{Extended_Pictographic}/gu, message: "No emoji." },
  { rule: "exclamation", pattern: /!/g, message: "No exclamation marks." },
  { rule: "difficulty", pattern: /\bdifficulty\b/gi, message: "RPE is reps in reserve. Call it RPE, not difficulty." },
  {
    rule: "shorthand",
    pattern: /\bwk(?:s|\d+)?\b/gi,
    message: "Write week in full.",
  },
  {
    rule: "app_name",
    pattern: /\btopset\b/gi,
    message:
      "The lifter is already in Topset. Talk about their training, and say where a number comes from in plain words.",
  },
];

const RPE_MENTION = /(?:\bRPE\s*|@\s*)(\d+(?:\.\d+)?)(?:\s*[–-]\s*(\d+(?:\.\d+)?))?/gi;
const isRpe = (value: number): boolean => RPE_VALUES.some((rpe) => rpe === value);

function rpeSpans(field: string, text: string): LintSpan[] {
  const spans: LintSpan[] = [];
  for (const match of text.matchAll(RPE_MENTION)) {
    const values = [match[1], match[2]].filter((value) => value !== undefined).map(Number);
    if (values.every(isRpe)) {
      continue;
    }
    const start = match.index;
    spans.push({
      field,
      start,
      end: start + match[0].length,
      text: match[0],
      rule: "rpe_range",
      message: "RPE is a whole number from 6 to 10.",
    });
  }
  return spans;
}

/** Every place one text breaks a voice rule. Empty when it is clean. */
export function lintText(field: string, text: string): LintSpan[] {
  const spans = [UNIT_RULES[displayUnit()], ...RULES].flatMap((rule) =>
    [...text.matchAll(rule.pattern)].map((match) => ({
      field,
      start: match.index,
      end: match.index + match[0].length,
      text: match[0],
      rule: rule.rule,
      message: rule.message,
    })),
  );
  return [...spans, ...rpeSpans(field, text)].toSorted((a, b) => a.start - b.start);
}

/** Lints several fields at once: lint_failed with every span, or null when all are clean. */
export function lintFields(fields: Readonly<Record<string, string | null | undefined>>): Failure | null {
  const spans = Object.entries(fields).flatMap(([field, text]) =>
    text === null || text === undefined || text === "" ? [] : lintText(field, text),
  );
  if (spans.length === 0) {
    return null;
  }
  const first = spans[0];
  return failure(
    "lint_failed",
    {
      message: `${first?.field ?? "Text"} breaks a voice rule: ${first?.message ?? ""}`.trim(),
      fix: "Rewrite the words details.spans points at and call again.",
    },
    { spans },
  );
}
