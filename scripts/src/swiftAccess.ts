// A Swift file uses only what it may see: another module's public members, or
// its internal ones in a test that imports it with @testable. Swift's compiler
// decides, but only a Mac can compile most of the app, so this reads the
// package's text and finds a file that
//
// 1. uses a name (`.gold`) that the modules it imports declare, none of them publicly,
// 2. reaches a member that isn't public, along a path it can follow (swiftPaths.ts),
// 3. makes a public type whose init isn't public, or
// 4. uses a type's private member from another file of that type, which happens
//    when a long file is split in two.
//
// It has no types to go by, so it can miss one; the Mac build still decides.
import { APPLE_NAMES } from "./appleNames.ts";
import type { Problem } from "./problem.ts";
import { isType, refusedOnPaths } from "./swiftPaths.ts";
import { KIT_CODE, canUse } from "./swiftSource.ts";
import type { Declared, Package, Sources, SwiftFile } from "./swiftSource.ts";

/** Its module is one the file imports, so an import is not what is missing. */
const isImported = (file: SwiftFile, member: Declared): boolean => file.imports.has(member.module);

/** The file writes the member's type in full, and the package declares that type rather than extending Apple's. */
const namesType = (file: SwiftFile, { path }: Declared, all: Package): boolean =>
  isType(path, all) && (path.includes(".") ? file.code.includes(path) : file.words.has(path));

function hiddenNames(file: SwiftFile, all: Package): Declared[] {
  const used = new Set([...file.code.matchAll(/\.`?([a-zA-Z_]\w*)/g)].map((match) => match[1] ?? ""));
  return [...used].flatMap((name) => {
    const declared = (all.byName.get(name) ?? []).filter(({ owner }) => owner !== null);
    const first = declared.find(
      (member) => isImported(file, member) && !member.isPrivate && namesType(file, member, all),
    );
    const isLabel = new RegExp(`\\b${name}: \\(*\\[*[A-Z]`).test(file.code);
    return first === undefined || isLabel || APPLE_NAMES.has(name) || declared.some((each) => maySee(file, each))
      ? []
      : [first];
  });
}

/** Usable, or public in a module the file doesn't import: then the import is what is missing. */
const maySee = (file: SwiftFile, member: Declared): boolean =>
  canUse(file, member) || (member.isPublic && !isImported(file, member));

function hiddenInits(file: SwiftFile, all: Package): Declared[] {
  const made = new Set(
    [...file.code.matchAll(/(?<![\w.#@])([A-Z]\w*)\((?!rawValue:|modelContainer:)/g)].map((match) => match[1] ?? ""),
  );
  return [...made].flatMap((name) => {
    const [type, ...others] = (all.byName.get(name) ?? []).filter(({ owner }) => owner === null);
    if (
      type === undefined ||
      others.length > 0 ||
      !type.isPublic ||
      !["struct", "class", "actor"].includes(type.kind)
    ) {
      return [];
    }
    const inits = (all.byPath.get(type.path) ?? []).filter(({ kind }) => kind === "init");
    return file.inside.has(type.module) || !isImported(file, type) || inits.some((init) => canUse(file, init))
      ? []
      : [{ ...type, owner: name, name: "init" }];
  });
}

/** Private members of the types this file adds to, named here without a type before them. */
function hiddenInOtherFiles(file: SwiftFile, all: Package): Declared[] {
  const types = new Set(file.members.flatMap(({ owner, path }) => (owner === null ? [] : [path])));
  const ours = new Set([...types].filter((path) => isType(path, all)));
  return [...ours].flatMap((path) =>
    (all.byPath.get(path) ?? []).filter(
      (member) =>
        member.isPrivate &&
        member.owner !== null &&
        member.kind !== "init" &&
        member.file !== file.file &&
        file.words.has(member.name) &&
        new RegExp(`(?<![\\w.])(?:[sS]elf\\.)?${member.name}\\b(?!:)`).test(file.code) &&
        !new RegExp(
          `\\b(?:let|var|func|case|for) \`?${member.name}\\b|\\b${member.name}(?:: |(?:, \\w+)* in\\b)|[[,(]\\s*${member.name} =`,
        ).test(file.code) &&
        !(all.byName.get(member.name) ?? []).some((each) => ours.has(each.path) && canUse(file, each)),
    ),
  );
}

function message({ name, owner, isPrivate, module }: Declared, file: SwiftFile): string {
  const use = `${owner}.${name}`;
  if (isPrivate) {
    return `${use} is private to another file. Take \`private\` off it, or move the code that uses it there.`;
  }
  return file.file.includes("/Tests/")
    ? `${use} isn't public in ${module}. Import it with \`@testable import ${module}\`.`
    : `${use} isn't public in ${module}. Mark it \`public\`, or use what ${module} already offers.`;
}

export function checkSwiftAccess({ swift, all }: Sources): Problem[] {
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap((file) => {
      const paths = refusedOnPaths(file, all).filter((member) => isImported(file, member));
      const hidden = [...hiddenNames(file, all), ...paths, ...hiddenInits(file, all), ...hiddenInOtherFiles(file, all)];
      return [...new Set(hidden.map((member) => message(member, file)))].map((text) => ({
        file: file.file,
        message: `${text} The Mac build refuses this one.`,
      }));
    });
}
