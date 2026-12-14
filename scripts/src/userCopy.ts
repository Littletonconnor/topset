// The words a lifter reads in the app follow Topset's voice: say what helps
// the lifter do next, never what Topset lacks; talk to the lifter as "you"
// and name Topset, never "we"; state facts without hype. This check catches
// the patterns a rule in prose kept missing. Judgment the patterns cannot
// see (length, order, tone for the moment) stays with the writer.
import type { Problem } from "./problem.ts";

const APP_SOURCE = /^apps\/ios\/.*\.swift$/;
const SKIPPED = [/\/Tests\//, /\/TopsetUITests\//, /\/Generated\//];

/** Lines whose literals no lifter reads: logs, crash reports and failures that end the app. */
const NOT_COPY = /\b(?:Diagnostics|Logger|logger|log)\.|fatalError\(|preconditionFailure\(|assert(?:ionFailure)?\(/;

const LITERAL = /"(?:[^"\\\n]|\\.)*"/g;

/** A Swift interpolation such as `\\(often)`: code, not words the lifter reads. */
const INTERPOLATION = /\\\([^()]*(?:\([^()]*\)[^()]*)*\)/g;

interface Pattern {
  readonly pattern: RegExp;
  readonly fix: string;
}

const PATTERNS: readonly Pattern[] = [
  {
    pattern: /\bno chatbot\b|\bthere(?:'s|’s| is| are) no\b|\bTopset (?:has|is) no\b|\bnothing else\b/i,
    fix: "Says what Topset lacks. Say what the lifter can do or gets instead, e.g. 'Ask Claude and it drafts a program here to review.'",
  },
  {
    pattern: /\bwithout (?:an? )?AI\b/i,
    fix: "Frames the app around AI it does not need. Describe the screen on its own terms; the no-AI state needs no apology.",
  },
  {
    pattern: /\b(?:[Ww]e|[Ww]e'll|[Ww]e're|[Ww]e've|[Ww]e’ll|[Ww]e’re|[Oo]ur|us)\b/,
    fix: "Talk to the lifter as 'you' and name Topset or the thing that acts; 'we' leaves the reader guessing who.",
  },
  {
    pattern: /\b(?:oops|whoops|uh-oh|awesome|amazing|simply|easily|please)\b/i,
    fix: "Drop the interjection or filler. State the fact and the next step plainly.",
  },
  {
    pattern: /[\p{L}\d)]!(?=[\s"]|$)/u,
    fix: "No exclamation marks. Let the number or the fact carry it.",
  },
  {
    pattern: /\bclick(?:s|ed|ing)?\b/i,
    fix: "On iPhone it's 'tap'.",
  },
  {
    pattern:
      /\b(?:takes|in) about (?:a|an|one|two|five|ten|\d+) (?:second|minute|hour)s?\b|\babout (?:a|an) (?:second|minute)\b/i,
    fix: "Drop the time estimate. Say what the step does; the lifter sees how long it takes.",
  },
  {
    pattern: /\b(?:this|the) screen\b|\bby itself\b|\bremembers your\b/i,
    fix: "Talks about the app instead of the lifter's next step. Cut it, or say what the lifter does.",
  },
  {
    pattern: /\busually\b|\boften\b|\b(?:if|when) you like\b|\bas usual\b/i,
    fix: "Hedges and reassurance cost a read and change nothing. State the fact, or cut the sentence.",
  },
  {
    pattern: /, ever\b|\bsomething went wrong\b/i,
    fix: "Empty reassurance or a vague error. Say what happened and what to do next.",
  },
  {
    pattern: /\bare you sure\b/i,
    fix: "Name the action and what it loses, e.g. 'Delete Push day? Its 4 workouts stay in History.'",
  },
];

function isComment(line: string): boolean {
  return /^\s*(?:\/\/|\*|\/\*)/.test(line);
}

/** Every pattern that a user-facing string literal in the app's Swift breaks, with the line it is on. */
export function checkUserCopy(files: readonly string[], read: (file: string) => string): Problem[] {
  return files
    .filter((file) => APP_SOURCE.test(file) && !SKIPPED.some((skip) => skip.test(file)))
    .flatMap((file) =>
      read(file)
        .split("\n")
        .flatMap((line, index) => {
          if (isComment(line) || NOT_COPY.test(line)) {
            return [];
          }
          const literals = line.match(LITERAL) ?? [];
          return literals.flatMap((literal) => {
            if (literal.includes("://")) {
              return [];
            }
            const words = literal.slice(1, -1).replaceAll(INTERPOLATION, " ");
            const found = PATTERNS.find(({ pattern }) => pattern.test(words));
            return found === undefined ? [] : [{ file: `${file}:${index + 1}`, message: `${literal} ${found.fix}` }];
          });
        }),
    );
}
