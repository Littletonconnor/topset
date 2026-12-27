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
//    a module it doesn't import (`missed.day.lifts`, swiftPaths.ts),
// 4. names a case or a type (`effort: .rpe`) that only modules it doesn't
//    import declare,
// 5. compares a member with a case of its type (`exercise.scheme == .topBackoff`)
//    when that type's module isn't imported, even where another type with the
//    same case is,
// 6. makes a value with `.init(…)` for a member (`figure: .init("1")`) whose
//    type is in a module it doesn't import (swiftInits.ts), or
// 7. uses one of the Apple members below without Apple's module.
//
// It has no types to go by, so it can miss one; the Mac build still decides.
// When it is wrong, the name is one Apple also declares: add it to APPLE_NAMES.
import { APPLE_MEMBERS, APPLE_NAMES, APPLE_TYPES } from "./appleNames.ts";
import { SWIFT_LAYERS } from "./layers.ts";
import type { Problem } from "./problem.ts";
import { refusedInits } from "./swiftInits.ts";
import { refusedComparisons, refusedOnPaths } from "./swiftPaths.ts";
import { KIT_CODE, canUse } from "./swiftSource.ts";
import type { Declared, Package, Sources, SwiftFile } from "./swiftSource.ts";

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
    if (elsewhere.length === 0 || declared.some((member) => canUse(file, member))) {
      return [];
    }
    // `(level: String, gain: Double)`: the file labels the value itself.
    const isLabel = new RegExp(`\\b${name}: \\(*\\[*[A-Z]`).test(file.code);
    return isLabel
      ? []
      : [{ module: [...new Set(elsewhere.map(({ module }) => module))].join(" or "), use: `.${name}` }];
  });
}

/** Public in a module the file could import but doesn't. */
const isMissing = (file: SwiftFile, member: Declared): boolean =>
  member.isPublic && !file.imports.has(member.module) && importable(file.module).includes(member.module);

/** Where Swift takes the type from what comes before: `effort: .rpe`, `== .warmup`, `case .working`. */
const IMPLICIT = /(?:[([,:={&|] *|\b(?:case|return|in|else) +|[?] +)\.([a-z]\w*)/g;

/** Cases, static members and types that only modules the file doesn't import declare. */
function unimportedNames(file: SwiftFile, all: Package): Missing[] {
  const found = (name: string, isKind: (member: Declared) => boolean): Missing[] => {
    const declared = (all.byName.get(name) ?? []).filter(isKind);
    // A type inside another can't be named alone from outside, so it is never the one that is missing.
    const missing = declared.filter(
      (member) => isMissing(file, member) && (member.owner !== null || member.path === name),
    );
    return APPLE_NAMES.has(name) || missing.length === 0 || declared.some((member) => canUse(file, member))
      ? []
      : [{ module: [...new Set(missing.map(({ module }) => module))].join(" or "), use: name }];
  };
  const names = (pattern: RegExp) => new Set([...file.code.matchAll(pattern)].map((match) => match[1] ?? ""));
  return [
    ...[...names(IMPLICIT)].flatMap((name) =>
      found(name, ({ isStatic }) => isStatic).map(({ module }) => ({ module, use: `.${name}` })),
    ),
    ...[...names(/(?<![\w.])([A-Z]\w*)/g)].flatMap((name) => found(name, ({ owner }) => owner === null)),
  ];
}

/** The declarations a use of `name` can mean: those on the type it is written after, else on a type the file names. */
function meanings(file: SwiftFile, name: string, all: Package): readonly Declared[] {
  const visible = (all.byName.get(name) ?? []).filter((member) => member.owner !== null && canUse(file, member));
  const direct = visible.filter((member) => file.code.includes(`${member.owner}.${name}`));
  const named = visible.filter((member) => file.words.has(member.owner ?? ""));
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
    ?.find(
      ({ kind, name, module, isPublic }) => kind !== "init" && used.has(name) && isPublic && !file.imports.has(module),
    );
  return member === undefined || !importable(file.module).includes(member.module)
    ? null
    : { module: member.module, use: `${type}.${member.name}` };
}

function unknownTypes(file: SwiftFile, { used, all }: Uses): Missing[] {
  const called = [...file.code.matchAll(/\b([a-z]\w*)\(/g)].map((match) => match[1] ?? "");
  const known = called.filter((name) => !APPLE_NAMES.has(name));
  // Written after a type of the package, as `Strip.width(…)`, a name Apple also declares isn't Apple's.
  const written = [...file.code.matchAll(/\b([A-Z]\w*)\.([a-z]\w*)/g)].flatMap(([, type = "", name = ""]) =>
    all.byOwner.get(type)?.some((member) => member.name === name) === true ? [name] : [],
  );
  return [...new Set([...used, ...known, ...written])].flatMap((name) => {
    const found = meanings(file, name, all).map(({ types }) =>
      types.map((type) => missingForType(file, type, { used, all })).find((missing) => missing !== null),
    );
    // Where one reading of the name needs no import, take that one.
    const [first] = found;
    return first === undefined || found.includes(undefined) ? [] : [first];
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
    ...unimportedNames(file, all),
    ...[...refusedOnPaths(file, all), ...refusedComparisons(file, all), ...refusedInits(file, all)]
      .filter((member) => isMissing(file, member))
      .map((member) => ({ module: member.module, use: `${member.owner}.${member.name}` })),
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

export function checkSwiftImports({ swift, all }: Sources): Problem[] {
  return swift.filter(({ file }) => KIT_CODE.test(file)).flatMap((file) => missingImports(file, all));
}
