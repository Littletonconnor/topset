// The number check on an insight's words. Every quantity
// the headline or body states must be one of the frozen figures' numbers, or
// a count of the figures' days or weeks; the call fails with
// unsupported_number and names the number, so the AI can drop it or add the
// figure that holds it. Also the voice rules every AI text passes.
import type { InsightFigure } from "@topset/schema/insightParts.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { numbersIn } from "./reportChecks.ts";
import { lintFields } from "./voiceLint.ts";

const N = String.raw`(\d[\d,]*(?:\.\d+)?)`;

/** Quantities a claim can state: a number with a unit, after RPE or @, either side of ×, after e1RM or max. */
const PATTERNS: readonly RegExp[] = [
  new RegExp(
    String.raw`${N}\s*(?:lb|lbs|pounds|kg|kgs|kilos?|kilograms?|reps?|sets?|%|ms|h|min|records?|sessions?|weeks?|days?)\b`,
    "gi",
  ),
  new RegExp(String.raw`(?:RPE|@)\s*${N}`, "gi"),
  new RegExp(String.raw`${N}\s*[×x]\s*(?=\d)`, "gi"),
  new RegExp(String.raw`[×x]\s*${N}`, "gi"),
  new RegExp(String.raw`(?:e1RM|1RM|max)\D{0,12}?${N}`, "gi"),
  new RegExp(String.raw`${N}\s*(?:of|/)\s*\d`, "gi"),
  new RegExp(String.raw`(?:of|/)\s*${N}`, "gi"),
];

/** Days and weeks each figure's period spans, so "in 7 weeks" about a 7-week block passes. */
function periodCounts(figures: readonly InsightFigure[]): Set<number> {
  const out = new Set<number>();
  for (const figure of figures) {
    const days = Math.round((Date.parse(figure.period.to) - Date.parse(figure.period.from)) / 86_400_000) + 1;
    out.add(days);
    out.add(Math.round(days / 7));
    out.add(Math.ceil(days / 7));
    for (const point of figure.series) {
      const weeks = Math.round((Date.parse(figure.period.to) - Date.parse(point.date)) / (7 * 86_400_000));
      out.add(weeks);
    }
  }
  return out;
}

export interface Unsupported {
  readonly field: string;
  readonly text: string;
}

/** Quantities in the text that no figure backs. */
export function unsupportedNumbers(
  fields: Readonly<Record<string, string | null | undefined>>,
  figures: readonly InsightFigure[],
): Unsupported[] {
  const known = numbersIn(figures, periodCounts(figures));
  const found = Object.entries(fields).flatMap(([field, text]) =>
    PATTERNS.flatMap((pattern) =>
      [...(text ?? "").matchAll(pattern)].map((match) => ({ field, text: match[1] ?? "" })),
    ),
  );
  const missing = found.filter((item) => !known.has(Math.round(Math.abs(Number(item.text.replaceAll(",", ""))))));
  return missing.filter((item, index) => missing.findIndex((other) => other.text === item.text) === index);
}

/** Voice rules first, then the number check. */
export function checkInsightText(
  fields: { readonly headline: string; readonly body: string | null },
  figures: readonly InsightFigure[],
): Failure | null {
  const lint = lintFields(fields);
  if (lint !== null) {
    return lint;
  }
  const missing = unsupportedNumbers(fields, figures);
  const first = missing[0];
  if (first === undefined) {
    return null;
  }
  return failure(
    "unsupported_number",
    {
      message: `"${first.text}" in the ${first.field} isn't in the figures Topset resolved.`,
      fix: "Add a figure that holds the number, or write the sentence without it.",
    },
    {
      numbers: missing.map((item) => item.text),
      figures: figures.map((figure) => ({ label: figure.label, display: figure.display })),
    },
  );
}
