// A call passes what its function or init asks for, in order. Changing what one
// takes breaks every caller, and so do two pull requests that merge cleanly when
// one adds a parameter and the other a call; on Linux nothing says so.
// This compares the argument labels of each call it can follow to its
// declarations (`Race(…)`, `PlanText.lines(…)`) with those.
import { APPLE_NAMES } from "./appleNames.ts";
import type { Problem } from "./problem.ts";
import { isType, pastBracket } from "./swiftPaths.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Declared, Package, Sources, SwiftFile } from "./swiftSource.ts";

interface Parameter {
  /** The label a caller writes, "" for `_`. */
  readonly label: string;
  /** It has a default, or a closure written after the call can fill it. */
  readonly canBeLeftOut: boolean;
  readonly takesMany: boolean;
}

/** Brackets hold their commas, and so does `Dictionary<String, Int>`, but not the `<` of `0..<count` or `a < b`. */
const BRACKET = /[([{]|(?<=\w)<(?=\S)|[)\]}]|(?<![-\s])>|,/g;

/** The text split at the commas that no bracket holds. */
function parts(text: string): string[] {
  const found: string[] = [];
  let open = "";
  let start = 0;
  for (const { 0: each, index } of text.matchAll(BRACKET)) {
    if (each === "," && open === "") {
      found.push(text.slice(start, index));
      start = index + 1;
    } else if ("([{<".includes(each)) {
      open += each;
    } else if (each !== "," && (each !== ">" || open.endsWith("<"))) {
      open = open.slice(0, -1);
    }
  }
  return [...found, text.slice(start)].map((part) => part.trim()).filter((part) => part !== "");
}

const parameters = (rest: string): Parameter[] =>
  parts(rest.slice(rest.indexOf("(") + 1, -1)).map((part) => {
    const label = /^(?:@\w+\s+)*`?(\w+)/.exec(part)?.[1] ?? "";
    return {
      label: label === "_" ? "" : label,
      canBeLeftOut: part.includes(" = ") || part.includes("->"),
      takesMany: part.includes("..."),
    };
  });

/** What a struct with no init of its own is made with: its stored properties. Null when this can't tell. */
function memberwise(members: readonly Declared[]): Parameter[] | null {
  const stored = members.filter(
    ({ kind, isStatic, rest }) =>
      (kind === "var" || kind === "let") &&
      !isStatic &&
      !/^[^=\n]*\{/.test(rest) &&
      !(kind === "let" && /^[^\n]*? = /.test(rest)),
  );
  return stored.some(({ line, isPrivate }) => isPrivate || line.includes("@") || line.includes("lazy"))
    ? null
    : stored.map(({ name, kind, rest }) => {
        const said = rest.split("\n", 1)[0] ?? "";
        const isOptional = kind === "var" && /\?\s*$/.test(said);
        return {
          label: name,
          canBeLeftOut: isOptional || said.includes(" = ") || said.includes("->"),
          takesMany: false,
        };
      });
}

/** The labels a call writes: "" for a value with none. */
const labels = (args: string): string[] => parts(args).map((part) => /^`?(\w+)`?:(?!:)/.exec(part)?.[1] ?? "");

function fits(wanted: readonly Parameter[], given: readonly string[]): boolean {
  let at = 0;
  for (const parameter of wanted) {
    if (given[at] === parameter.label && at < given.length) {
      at += 1;
      while (parameter.takesMany && given[at] === "") {
        at += 1;
      }
    } else if (!parameter.canBeLeftOut && !parameter.takesMany) {
      return false;
    }
  }
  return at === given.length;
}

/** What each declaration the call can mean asks for, or null when this can't tell. */
function asked(call: { path: string; name: string }, all: Package): Parameter[][] | null {
  const members = all.byPath.get(call.path) ?? [];
  const found = members.filter(({ name, owner }) => owner !== null && name === call.name);
  if (found.length === 0 && call.name !== "init") {
    return null;
  }
  if (found.some(({ kind, isStatic }) => kind !== "init" && (kind !== "func" || !isStatic))) {
    return null;
  }
  return call.name === "init" ? askedOfInit(members, found) : found.map(({ rest }) => parameters(rest));
}

function askedOfInit(members: readonly Declared[], inits: readonly Declared[]): Parameter[][] | null {
  const written = inits.map(({ rest }) => parameters(rest));
  const type = members.find(({ owner }) => owner === null);
  if (type?.kind !== "struct") {
    return null;
  }
  if (inits.some(({ isAdded }) => !isAdded)) {
    return written;
  }
  const given = memberwise(members.filter(({ isAdded }) => !isAdded));
  return given === null ? null : [...written, given];
}

const CALL = /(?<![\w.#@])((?:[A-Z]\w*\.)*[A-Z]\w*)(?:\.([a-z]\w*))?\(/g;

/** What a call on a type can mean: `Race(…)` or `PlanText.lines(…)`. */
function askedOfType(call: { path: string; name: string }, all: Package): Parameter[][] | null {
  const homes = all.byName.get(call.path)?.filter(({ owner }) => owner === null) ?? [];
  const isOnly = call.path.includes(".") || homes.length === 1;
  return isOnly && isType(call.path, all) ? asked(call, all) : null;
}

const OWN_CALL = /(?<![\w.#@$])(?:self\.)?([a-z]\w*)\(/g;

/** What a call with no type before it can mean: a function of a type in this file, and any other so named. */
function askedOfOwn(file: SwiftFile, name: string, all: Package): Parameter[][] | null {
  const isOwn = file.members.some((member) => member.name === name && member.kind === "func");
  const isLocal = new RegExp(`\\b(?:let|var) ${name}\\b|\\b${name}(?:, \\w+)* in\\b|\\b${name}: `).test(file.code);
  const found = all.byName.get(name) ?? [];
  const written = file.code.match(new RegExp(`\\bfunc ${name}\\b`, "g"))?.length ?? 0;
  const own = file.members.filter((member) => member.name === name).length;
  return !isOwn || APPLE_NAMES.has(name) || isLocal || written !== own || found.some(({ kind }) => kind !== "func")
    ? null
    : found.map(({ rest }) => parameters(rest));
}

const list = (names: readonly string[]): string => names.map((name) => `${name || "_"}:`).join("");

/** The call that opens at `open` as a problem, when it fits none of what it can mean. */
function misfit(file: SwiftFile, call: { said: string; open: number }, wanted: Parameter[][] | null): string[] {
  const args = file.code.slice(call.open + 1, pastBracket(file.code, call.open) - 1);
  // `usual(of:current:)` names a function without calling it, and every Decodable type has `init(from: decoder)`.
  if (wanted === null || /^(?:\w+:)+$|^from: decoder$/.test(args) || wanted.some((each) => fits(each, labels(args)))) {
    return [];
  }
  const declared = list((wanted[0] ?? []).map(({ label }) => label));
  return [`${call.said}(${list(labels(args))}) doesn't match its declaration, (${declared}).`];
}

function brokenCalls(file: SwiftFile, all: Package): string[] {
  const onTypes = [...file.code.matchAll(CALL)].flatMap(({ 0: said, 1: path = "", 2: name = "init", index }) =>
    misfit(file, { said: said.slice(0, -1), open: index + said.length - 1 }, askedOfType({ path, name }, all)),
  );
  const own = [...file.code.matchAll(OWN_CALL)].flatMap(({ 0: said, 1: name = "", index }) =>
    /\bfunc $/.test(file.code.slice(0, index).slice(-5))
      ? []
      : misfit(file, { said: name, open: index + said.length - 1 }, askedOfOwn(file, name, all)),
  );
  return [...onTypes, ...own];
}

export function checkSwiftCalls({ swift, all }: Sources): Problem[] {
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap((file) =>
      [...new Set(brokenCalls(file, all))].map((message) => ({
        file: file.file,
        message: `${message} The Mac build refuses it.`,
      })),
    );
}
