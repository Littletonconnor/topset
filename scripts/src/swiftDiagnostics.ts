// The app's failures and notes reach crash reporting only through Diagnostics
// (RFC 0015, parts 3 and 4), so three things are checked in every shipped Swift
// file: a catch that handles any error reports it, throws, or hands the error
// on; a read or write whose failure `try?` would drop is reported too; and the
// keys of every Diagnostics.note pass the same rules as the API's log fields.
// Diagnostics.note's StaticString message and typed values cover the rest.
import { SWIFT_LAYERS } from "./layers.ts";
import { logKeyProblem } from "./logKeys.ts";
import type { Problem } from "./problem.ts";

const SOURCES = "apps/ios/Packages/TopsetKit/Sources/";

/** Targets that can reach Diagnostics: Store and every target that imports it. The others throw or show. */
const REPORTING = new Set(
  Object.entries(SWIFT_LAYERS).flatMap(([target, imports]) =>
    target === "Store" || imports.includes("Store") ? [target] : [],
  ),
);

function reports(file: string): boolean {
  const [target = ""] = file.slice(SOURCES.length).split("/");
  return file.startsWith(SOURCES) && file.endsWith(".swift") && REPORTING.has(target);
}

/** The text between the bracket at `open` and its match, or null when it never closes. */
function enclosed(text: string, open: number): string | null {
  const [opening, closing] = text[open] === "(" ? ["(", ")"] : ["{", "}"];
  let depth = 0;
  for (let index = open; index < text.length; index += 1) {
    if (text[index] === opening) {
      depth += 1;
    } else if (text[index] === closing) {
      depth -= 1;
      if (depth === 0) {
        return text.slice(open + 1, index);
      }
    }
  }
  return null;
}

// `catch {` and `catch let error {` catch every error; a catch with a pattern
// (`catch APIError.unauthorized {`) handles one expected case.
const CATCH_ALL = /\bcatch(?:\s+let\s+error)?\s*\{/gu;
// Reported, thrown, a crash (`fatalError`), shown to the lifter (`failure =
// Self.text(error)`, `phase = .failed(error)`), or handed to the screen's own
// failure handler (`fail(error)`, `record(error)`). Handing it to anything
// else, such as print(error), never reaches crash reporting.
const HANDLED =
  /\bDiagnostics\.report\(|\bthrow\b|\bfatalError\(|(?:^|[;{])\s*(?:self\.)?[A-Za-z][\w.]*\s*=(?!=)[^\n;]*\berror\b|\b(?:fail|record)\(\s*error\s*\)/mu;

const CATCH_MESSAGE =
  'A catch that handles every error calls Diagnostics.report(error, area: "<component>.<action>") next to its log line, ' +
  "throws, hands `error` on or shows it, so the failure reaches crash reporting. Catch an expected case by its pattern, or use try? where failing is normal.";

function lineOf(text: string, index: number): number {
  return text.slice(0, index).split("\n").length;
}

function catchProblems(file: string, text: string): Problem[] {
  return [...text.matchAll(CATCH_ALL)].flatMap((match) => {
    const body = enclosed(text, match.index + match[0].length - 1) ?? "";
    return HANDLED.test(body) ? [] : [{ file, message: `line ${lineOf(text, match.index)}: ${CATCH_MESSAGE}` }];
  });
}

// A read, write or conversion that never fails on a healthy phone. `try?` on
// one shows the lifter an empty screen and tells nobody.
const DROPPED =
  /\btry\?\s+(?:await\s+)?(?:[\w.]|\([^()\n]*\))*\.(?:fetch|fetchCount|save|encode|decode|applying|result|delete)\(/gu;

const DROPPED_MESSAGE =
  "try? drops this failure: write Diagnostics.attempt { try ... }, which gives nil the same way and reports the error.";

function droppedProblems(file: string, text: string): Problem[] {
  return [...text.matchAll(DROPPED)].map((match) => ({
    file,
    message: `line ${lineOf(text, match.index)}: ${DROPPED_MESSAGE}`,
  }));
}

const NOTE = /\bDiagnostics\.(?:note|timing)\(/gu;
const KEY = /"([^"\\]*)"\s*:/gu;

function noteProblems(file: string, text: string): Problem[] {
  return [...text.matchAll(NOTE)].flatMap((match) => {
    const call = enclosed(text, match.index + match[0].length - 1) ?? "";
    return [...call.matchAll(KEY)].flatMap(([, key = ""]) => {
      const problem = logKeyProblem(key);
      return problem === null ? [] : [{ file, message: `line ${lineOf(text, match.index)}: ${problem}` }];
    });
  });
}

export function checkSwiftDiagnostics(files: readonly string[], read: (file: string) => string): Problem[] {
  const sources = files.filter(reports).map((file) => ({ file, text: read(file) }));
  return [
    ...sources.flatMap(({ file, text }) => catchProblems(file, text)),
    ...sources.flatMap(({ file, text }) => droppedProblems(file, text)),
    ...sources.flatMap(({ file, text }) => noteProblems(file, text)),
  ];
}
