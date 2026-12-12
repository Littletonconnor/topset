// Reads the timings the Swift compiler prints with -debug-time-function-bodies
// and -debug-time-expression-type-checking, and names the slowest: the
// function bodies and expressions where type checking spends its time, which
// are the places to add a type annotation or split an expression.

export interface SlowCheck {
  readonly ms: number;
  /** "Sources/Home/HomeScreen.swift:42:17", relative to the package. */
  readonly where: string;
  /** "instance method body()", or "expression" for an expression timing. */
  readonly what: string;
}

const TIMING = /^(\d+(?:\.\d+)?)ms\t([^\t]+?):(\d+):(\d+)(?:\t(.*))?$/;

/** One timing line as a check, or null for any other line. */
function parseLine(line: string, root: string): SlowCheck | null {
  const match = TIMING.exec(line.trim());
  if (match === null) {
    return null;
  }
  const [, ms = "0", file = "", row = "", column = "", what = ""] = match;
  const relative = file.startsWith(root) ? file.slice(root.length) : file;
  return {
    ms: Number(ms),
    where: `${relative}:${row}:${column}`,
    what: what.trim() === "" ? "expression" : what.trim(),
  };
}

/** The slowest checks in a build log, slowest first, each place once, at or above `atLeastMs`. */
export function slowTypeChecks(log: string, options: { atLeastMs: number; root: string; limit: number }): SlowCheck[] {
  const slowest = new Map<string, SlowCheck>();
  for (const line of log.split("\n")) {
    const check = parseLine(line, options.root);
    const seen = check === null ? undefined : slowest.get(check.where);
    if (check !== null && check.ms >= options.atLeastMs && (seen === undefined || seen.ms < check.ms)) {
      slowest.set(check.where, check);
    }
  }
  return [...slowest.values()].toSorted((a, b) => b.ms - a.ms).slice(0, options.limit);
}
