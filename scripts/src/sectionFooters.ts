// A grey footer under a list section keeps only what the lifter needs at the
// moment of acting: a consequence, an error, a live value or a consent line.
// Anything longer is an explanation, and explanations live once in an info
// sheet (`InfoTopic`), opened from the section header's ⓘ. A footer past two
// sentences or 25 words is the sign one grew back.
import type { Problem } from "./problem.ts";

const APP_SOURCE = /^apps\/ios\/.*\.swift$/;
const SKIPPED = [/\/Tests\//, /\/TopsetUITests\//, /\/Generated\//];

/** The most words a footer holds, the limit the voice sets for supporting text. */
export const FOOTER_WORDS = 25;
/** The most sentences a footer holds. */
export const FOOTER_SENTENCES = 2;

const FOOTER_START = /\bfooter:\s*\{/;
const LITERAL = /"(?:[^"\\\n]|\\.)*"/g;
/** A Swift interpolation such as `\\(count)`: one value the lifter reads as one word. */
const INTERPOLATION = /\\\([^()]*(?:\([^()]*\)[^()]*)*\)/g;

/** How far a line moves the brace depth, ignoring braces inside string literals. */
function braceChange(line: string): number {
  const code = line.replaceAll(LITERAL, "");
  return code.split("{").length - code.split("}").length;
}

/** The string literals on a line, unless the line is a comment. */
function literals(line: string): string[] {
  return /^\s*\/\//.test(line) ? [] : (line.match(LITERAL) ?? []).map((literal) => literal.slice(1, -1));
}

/** The words of every literal from a footer's opening brace to its closing one. */
function footerTexts(lines: readonly string[], index: number, start: number): string[] {
  const texts: string[] = [];
  let depth = 0;
  for (let at = index; at < lines.length; at += 1) {
    const line = at === index ? (lines[at] ?? "").slice(start) : (lines[at] ?? "");
    texts.push(...literals(line));
    depth += braceChange(line);
    if (depth <= 0) {
      break;
    }
  }
  return texts;
}

/** The footer closures in one Swift file: the line each starts on and the words of each `Text`. */
function footers(source: string): { line: number; texts: string[] }[] {
  const lines = source.split("\n");
  return lines.flatMap((line, index) => {
    const start = line.search(FOOTER_START);
    return start < 0 ? [] : [{ line: index + 1, texts: footerTexts(lines, index, start) }];
  });
}

/** How a footer's words count: an interpolation is one word, sentences end at `.`, `?` or `!`. */
export function measure(text: string): { words: number; sentences: number } {
  const plain = text.replaceAll(INTERPOLATION, "x");
  const words = plain.split(/\s+/).filter((word) => /[\p{L}\d]/u.test(word)).length;
  const sentences = plain.split(/[.?!](?:\s|$)/).filter((part) => /[\p{L}\d]/u.test(part)).length;
  return { words, sentences };
}

/** Every section footer in the app whose text runs past two sentences or 25 words. */
export function checkSectionFooters(files: readonly string[], read: (file: string) => string): Problem[] {
  return files
    .filter((file) => APP_SOURCE.test(file) && !SKIPPED.some((skip) => skip.test(file)))
    .flatMap((file) =>
      footers(read(file)).flatMap(({ line, texts }) =>
        texts.flatMap((text) => {
          const { words, sentences } = measure(text);
          if (words <= FOOTER_WORDS && sentences <= FOOTER_SENTENCES) {
            return [];
          }
          return [
            {
              file: `${file}:${line}`,
              message: `Footer "${text}" runs ${words} words in ${sentences} sentences. Keep a footer to a consequence, an error or a live value (${FOOTER_SENTENCES} sentences, ${FOOTER_WORDS} words); move the explanation to an InfoTopic and put InfoHeader on the section.`,
            },
          ];
        }),
      ),
    );
}
