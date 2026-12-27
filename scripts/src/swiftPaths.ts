// Follows an expression from a type the file names to each member it reaches:
// `MissedDaySheet.pegs(week).map(\.lifts)` goes from the sheet to its pegs to
// their lifts. It answers with the first member on the way that the file may
// not use, because its module isn't imported or it isn't public there.
import { canUse } from "./swiftSource.ts";
import type { Declared, Package, SwiftFile } from "./swiftSource.ts";

interface Step {
  readonly name: string;
  /** What it is called with, or null when it isn't called. */
  readonly args: string | null;
}

/** Swift's own steps from a list or an optional to what is in it. */
const THROUGH = new Set([
  "map",
  "compactMap",
  "flatMap",
  "filter",
  "allSatisfy",
  "contains",
  "first",
  "last",
  "sorted",
]);
/** Said of the list itself, whatever its elements also call that. */
const OF_THE_LIST = new Set(["isEmpty", "count", "indices"]);
const TO_VALUE = new Set(["map", "compactMap", "flatMap"]);

/** The index just past the bracket that closes the one at `open`. */
export function pastBracket(code: string, open: number): number {
  let depth = 0;
  for (let at = open; at < code.length; at += 1) {
    depth += "([".includes(code.charAt(at)) ? 1 : 0;
    depth -= ")]".includes(code.charAt(at)) ? 1 : 0;
    if (depth === 0) {
      return at + 1;
    }
  }
  return code.length;
}

const NEXT = /\??\s*\.(\w+)/y;

/** The steps written after the name that ends at `from`: its own call first, as a step with no name. */
function stepsAfter(code: string, from: number): Step[] {
  const steps: Step[] = [];
  let at = from;
  let name = "";
  for (;;) {
    let end = code[at] === "(" ? pastBracket(code, at) : at;
    steps.push({ name, args: end === at ? null : code.slice(at + 1, end - 1) });
    // `pegs[2]` is one of the pegs, so what follows is said of the same type.
    while (code[end] === "[") {
      end = pastBracket(code, end);
    }
    NEXT.lastIndex = end;
    const next = NEXT.exec(code);
    if (next === null) {
      return steps;
    }
    name = next[1] ?? "";
    at = NEXT.lastIndex;
  }
}

/** Declared in the package, not only extended there as String is. */
export const isType = (path: string, all: Package): boolean =>
  all.byPath.get(path)?.some(({ owner }) => owner === null) ?? false;

/** A type's full name from how it is written inside `within`, as Swift looks it up: the nearest one out. */
function typePath(ref: string, within: string, all: Package): string | null {
  const around = within.split(".");
  for (let depth = around.length; depth >= 0; depth -= 1) {
    const path = [...around.slice(0, depth), ref].filter((part) => part !== "").join(".");
    if (isType(path, all)) {
      return path;
    }
  }
  return null;
}

/** Where a walk along a path ends: at a member the file may not use, at a type, or nowhere it can follow. */
type End = { readonly refused: Declared } | { readonly type: string } | null;

function throughList(file: SwiftFile, at: { type: string; step: Step }, all: Package): End {
  const inner = /^(?:where: )?\\\.([\w.]+)/.exec(at.step.args ?? "")?.[1];
  const end =
    inner === undefined
      ? null
      : walk(file, { type: at.type, steps: inner.split(".").map((name) => ({ name, args: null })) }, all);
  return (end !== null && "refused" in end) || TO_VALUE.has(at.step.name) ? end : { type: at.type };
}

function oneStep(file: SwiftFile, at: { type: string; step: Step }, all: Package): End {
  const nested = `${at.type}.${at.step.name}`;
  if (isType(nested, all)) {
    return { type: nested };
  }
  if (OF_THE_LIST.has(at.step.name)) {
    return null;
  }
  const found = (all.byPath.get(at.type) ?? []).filter(({ owner, name }) => owner !== null && name === at.step.name);
  const [member] = found;
  if (member === undefined) {
    return THROUGH.has(at.step.name) ? throughList(file, at, all) : null;
  }
  // Two modules that declare the name tell nothing about what comes next.
  if (new Set(found.map(({ module }) => module)).size > 1) {
    return null;
  }
  return found.some((each) => canUse(file, each)) ? heldType(member, at.type, all) : { refused: member };
}

/** The one type a member says it holds or returns. */
export function heldType(member: Declared, within: string, all: Package): End {
  const [ref, ...others] = member.refs;
  const type = ref === undefined || others.length > 0 ? null : typePath(ref, within, all);
  return type === null ? null : { type };
}

function walk(file: SwiftFile, path: { type: string; steps: readonly Step[] }, all: Package): End {
  let end: End = { type: path.type };
  for (const step of path.steps) {
    end = oneStep(file, { type: end.type, step }, all);
    if (end === null || "refused" in end) {
      return end;
    }
  }
  return end;
}

const WRITTEN_TYPE = /\b(\w+): (?:some |any )?\[?([A-Z][\w.]*)[\]?]*/g;

/** The names the file gives exactly one type in writing, never a value it also names without one. */
function writtenTypes(file: SwiftFile): Map<string, string> {
  const types = new Map<string, Set<string>>();
  for (const [, name = "", type = ""] of file.code.matchAll(WRITTEN_TYPE)) {
    types.set(name, (types.get(name) ?? new Set()).add(type));
  }
  return new Map(
    [...types].flatMap(([name, [type = "", ...others]]) =>
      others.length > 0 ||
      new RegExp(`\\b(?:let|var) ${name}(?: =|\\b *[,}])|\\b${name}(?:, \\w+)* in\\b`).test(file.code)
        ? []
        : [[name, type] as const],
    ),
  );
}

/** Every member the file reaches from a type or a value it writes the type of, but may not use. */
export function refusedOnPaths(file: SwiftFile, all: Package): Declared[] {
  const types = writtenTypes(file);
  const inside = file.members.find(({ owner }) => owner !== null)?.path ?? "";
  return [...file.code.matchAll(/(?<![\w.\\])[A-Za-z_]\w*/g)].flatMap((match) => {
    const [name] = match;
    const ref = types.get(name) ?? (/^[A-Z]/.test(name) ? name : null);
    const type = ref === null ? null : typePath(ref, inside, all);
    if (type === null) {
      return [];
    }
    const [, ...steps] = stepsAfter(file.code, match.index + name.length);
    const end = walk(file, { type, steps }, all);
    return end !== null && "refused" in end ? [end.refused] : [];
  });
}

/** The type written last for `name` in the code above a use of it, or null when it was last bound without one. */
function typeAbove(above: string, name: string): string | null {
  const bindings = new RegExp(
    `\\b${name}: (?:some |any )?([A-Z][\\w.]*)|\\b(?:let|var) ${name}\\b|\\b${name}\\b[\\w, ]* in\\b`,
    "g",
  );
  return [...above.matchAll(bindings)].at(-1)?.[1] ?? null;
}

/** The members called `name` on the type that `type.member` holds. */
function heldMembers(file: SwiftFile, path: { type: string; member: string; name: string }, all: Package): Declared[] {
  const end = oneStep(file, { type: path.type, step: { name: path.member, args: null } }, all);
  const members = end !== null && "type" in end ? (all.byPath.get(end.type) ?? []) : [];
  return members.filter(({ owner, name }) => owner !== null && name === path.name);
}

/**
 * The cases a file compares a member with, `exercise.scheme == .topBackoff`, that it may not use. Swift takes the
 * case from the member's own type, so another type's case of the same name doesn't help.
 */
export function refusedComparisons(file: SwiftFile, all: Package): Declared[] {
  return [...file.code.matchAll(/(?<![\w.\\])([a-z]\w*)\.(\w+) *[!=]= *\.(\w+)/g)].flatMap((match) => {
    const [, value = "", member = "", name = ""] = match;
    const ref = typeAbove(file.code.slice(0, match.index), value);
    const type = ref === null ? null : typePath(ref, "", all);
    const cases = type === null ? [] : heldMembers(file, { type, member, name }, all);
    return cases.some((each) => canUse(file, each)) ? [] : cases.slice(0, 1);
  });
}
