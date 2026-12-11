// Checks on a report's words before it is saved: the voice rules for every
// section, and that the numbers it states as facts are Topset's own.
import type { SaveReportInput } from "@topset/schema/mcp/writeLog.ts";
import type { z } from "zod";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { lintFields } from "./voiceLint.ts";

type Input = z.infer<typeof SaveReportInput>;

/** Small counts (sets, reps, weeks, RPE) are left alone; larger numbers stated as facts must be in the figures. */
const CHECKED_FROM = 13;
const NUMBER = /\d[\d,]*(?:\.\d+)?/g;

export function sectionTexts(input: Input): Record<string, string | undefined> {
  return {
    reason: input.reason,
    headline: input.headline,
    volume: input.volume,
    recovery: input.recovery,
    next: input.next,
    ...Object.fromEntries(input.lifts.map((lift, i) => [`lifts[${i}].comment`, lift.comment])),
    ...Object.fromEntries((input.carry_forward ?? []).map((line, i) => [`carry_forward[${i}]`, line])),
  };
}

/** Every number anywhere in the figures, so the text can be checked against them. */
export function numbersIn(value: unknown, out = new Set<number>()): Set<number> {
  if (typeof value === "number") {
    out.add(Math.round(Math.abs(value)));
  } else if (typeof value === "string") {
    for (const match of value.matchAll(NUMBER)) {
      out.add(Math.round(Number(match[0].replaceAll(",", ""))));
    }
  } else if (Array.isArray(value)) {
    for (const item of value) {
      numbersIn(item, out);
    }
  } else if (typeof value === "object" && value !== null) {
    for (const item of Object.values(value)) {
      numbersIn(item, out);
    }
  }
  return out;
}

/**
 * Numbers the headline and volume line state that the period's figures don't
 * contain. Lift comments and next talk about plans ("315 next week"), so they
 * are not checked.
 */
function mismatches(input: Input, known: ReadonlySet<number>) {
  const fields = { headline: input.headline, volume: input.volume ?? "" };
  return Object.entries(fields).flatMap(([field, text]) =>
    [...text.matchAll(NUMBER)].flatMap((match) => {
      const value = Math.round(Number(match[0].replaceAll(",", "")));
      if (value < CHECKED_FROM || known.has(value)) {
        return [];
      }
      const start = match.index;
      return [
        {
          field,
          start,
          end: start + match[0].length,
          text: match[0],
          rule: "number_mismatch",
          message: `${match[0]} isn't in Topset's figures for the period.`,
        },
      ];
    }),
  );
}

export function checkReportText(input: Input, figures: unknown): Failure | null {
  const lint = lintFields(sectionTexts(input));
  if (lint !== null) {
    return lint;
  }
  const spans = mismatches(input, numbersIn(figures));
  if (spans.length === 0) {
    return null;
  }
  return failure(
    "lint_failed",
    {
      message: `The report quotes ${spans[0]?.text ?? "a number"}, which isn't in the period's figures.`,
      fix: "Quote numbers from get_training_summary for this period, or leave them out.",
    },
    { spans },
  );
}
