// A Swift file imports every module whose members it uses. The compiler
// insists on it (MemberImportVisibility in Package.swift), but only a Mac can
// compile the files that use SwiftUI or SwiftData, so a missing import used to
// fail there, half an hour after the push. This reads the package's text
// instead and finds a file that
//
// 1. uses a name (`.warmup`) that only modules it doesn't import declare,
// 2. uses a member whose type lives in a module it doesn't import, and then a
//    member of that type (`gear.items.map(\.id)`),
// 3. follows a value whose type it writes (`missed: MissedDay`) to a member in
//    a module it doesn't import (`missed.day.lifts`), or
// 4. uses one of the Apple members below without Apple's module.
//
// It has no types to go by, so it can miss one; the Mac build still decides.
// When it is wrong, the name is one Apple also declares: add it to APPLE_NAMES.
import { APPLE_MEMBERS, APPLE_NAMES, APPLE_TYPES } from "./appleNames.ts";
import { SWIFT_LAYERS } from "./layers.ts";
import type { Problem } from "./problem.ts";
import { canUse, readSources } from "./swiftSource.ts";
import type { Declared, Package, SwiftFile } from "./swiftSource.ts";

/** The names a file writes after a dot, and the package they are looked up in. */
interface Uses {
  readonly used: ReadonlySet<string>;
  readonly all: Package;
}

interface Missing {
  /** The module to import, or the few that could be meant: "Contracts or Training". */
  readonly module: string;
  readonly use: string;
}

/** The modules a file could import: those its layer allows, and for a test also the module it tests. */
function importable(module: string): readonly string[] {
  const subject = module.replace(/Tests$/, "");
  return [...(SWIFT_LAYERS[subject] ?? []), ...(subject === module ? [] : [subject])];
}

/** Names that only modules the file doesn't import declare, with those modules. */
function unknownNames(file: SwiftFile, { used, all }: Uses): Missing[] {
  const allowed = importable(file.module);
  return [...used].flatMap((name) => {
    const declared = all.byName.get(name) ?? [];
    const elsewhere = declared.filter((member) => member.isPublic && allowed.includes(member.module));
    // `(level: String, gain: Double)`: the file labels the value itself.
    const isLabel = new RegExp(`\\b${name}: \\(*\\[*[A-Z]`).test(file.code);
    if (isLabel || elsewhere.length === 0 || declared.some((member) => canUse(file, member))) {
      return [];
    }
    return [{ module: [...new Set(elsewhere.map(({ module }) => module))].join(" or "), use: `.${name}` }];
  });
}

/** The declarations a use of `name` can mean: those on the type it is written after, else on a type the file names. */
function meanings(file: SwiftFile, name: string, all: Package): readonly Declared[] {
  const visible = (all.byName.get(name) ?? []).filter((member) => member.owner !== null && canUse(file, member));
  const direct = visible.filter((member) => file.code.includes(`${member.owner}.${name}`));
  const named = visible.filter((member) => new RegExp(`\\b${member.owner}\\b`).test(file.code));
  return [direct, named, visible].find((group) => group.length > 0) ?? [];
}

/** What using a member of this type needs that the file doesn't import. */
function missingForType(file: SwiftFile, type: string, { used, all }: Uses): Missing | null {
  const apple = APPLE_TYPES[type];
  if (apple !== undefined) {
    return apple.some((module) => file.imports.has(module)) ? null : { module: "CoreGraphics", use: `a ${type}` };
  }
  const homes = all.byName.get(type)?.filter((member) => member.owner === null) ?? [];
  if (homes.length === 0 || homes.some((home) => file.imports.has(home.module))) {
    return null;
  }
  const member = all.byOwner
    .get(type)
    ?.find(({ name, module, isPublic }) => used.has(name) && isPublic && !file.imports.has(module));
  return member === undefined || !importable(file.module).includes(member.module)
    ? null
    : { module: member.module, use: `${type}.${member.name}` };
}

function unknownTypes(file: SwiftFile, { used, all }: Uses): Missing[] {
  const called = [...file.code.matchAll(/\b([a-z]\w*)\(/g)].map((match) => match[1] ?? "");
  const known = called.filter((name) => !APPLE_NAMES.has(name));
  return [...new Set([...used, ...known])].flatMap((name) => {
    const found = meanings(file, name, all).map(({ types }) =>
      types.map((type) => missingForType(file, type, { used, all })).find((missing) => missing !== null),
    );
    // Where one reading of the name needs no import, take that one.
    const [first] = found;
    return first === undefined || found.includes(undefined) ? [] : [first];
  });
}

const OUTER_TYPE = /\b(\w+): (?:some |any )?\[?([A-Z]\w*)[\]?]*/g;

/** The names the file gives exactly one type in writing, never a value it also names without one. */
function writtenTypes(file: SwiftFile): Map<string, string> {
  const types = new Map<string, Set<string>>();
  for (const [, name = "", type = ""] of file.code.matchAll(OUTER_TYPE)) {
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

/** The first member along `start.a.b` that lives in a module the file doesn't import. */
function missingAlong(file: SwiftFile, path: { start: string; steps: readonly string[] }, all: Package): Missing[] {
  let type = path.start;
  for (const step of path.steps) {
    const found = (all.byOwner.get(type) ?? []).filter(({ name }) => name === step);
    const [member] = found;
    // Apple's own (`first`) and names two modules declare tell nothing about what comes next.
    if (member === undefined || new Set(found.map(({ module }) => module)).size > 1) {
      return [];
    }
    if (!found.some((each) => canUse(file, each))) {
      return member.isPublic && importable(file.module).includes(member.module)
        ? [{ module: member.module, use: `${type}.${step}` }]
        : [];
    }
    const [next, ...others] = member.types;
    if (next === undefined || others.length > 0) {
      return [];
    }
    type = next;
  }
  return [];
}

function alongPaths(file: SwiftFile, all: Package): Missing[] {
  const types = writtenTypes(file);
  return [...file.code.matchAll(/(?<![\w.])(\w+)((?:\??\.\w+)+)/g)].flatMap(([, root = "", rest = ""]) => {
    const start = types.get(root);
    return start === undefined ? [] : missingAlong(file, { start, steps: rest.match(/\w+/g) ?? [] }, all);
  });
}

function appleMembers(file: SwiftFile): Missing[] {
  return APPLE_MEMBERS.flatMap(({ use, modules }) => {
    const found = use.exec(file.code)?.[0];
    const [module = ""] = modules;
    return found === undefined || modules.some((each) => file.imports.has(each)) ? [] : [{ module, use: found }];
  });
}

function missingImports(file: SwiftFile, all: Package): Problem[] {
  const names = [...file.code.matchAll(/\.`?([a-zA-Z_]\w*)/g)].map((match) => match[1] ?? "");
  const used = new Set(names.filter((name) => !APPLE_NAMES.has(name)));
  const missing = new Map<string, string>();
  for (const { module, use } of [
    ...unknownNames(file, { used, all }),
    ...unknownTypes(file, { used, all }),
    ...alongPaths(file, all),
    ...appleMembers(file),
  ]) {
    missing.set(module, missing.get(module) ?? use);
  }
  return [...missing].map(([module, use]) => ({
    file: file.file,
    message:
      `Import ${module}: the file uses ${use}, which the Mac build refuses without it. ` +
      "An import it turns out not to need does no harm; if many files trip on one name that Apple also uses, " +
      "add the name to APPLE_NAMES in scripts/src/appleNames.ts.",
  }));
}

const SOURCE = /^apps\/ios\/Packages\/TopsetKit\/(?:Sources|Tests)\/(?!.*\/Generated\/).*\.swift$/;

export function checkSwiftImports(files: readonly string[], read: (file: string) => string): Problem[] {
  const { swift, all } = readSources(files, read);
  return swift.filter(({ file }) => SOURCE.test(file)).flatMap((file) => missingImports(file, all));
}
