// TopsetKit's Swift files as text, with what each declares and imports and
// what its code may therefore use.
import { swiftMembers } from "./swiftMembers.ts";
import type { SwiftMember } from "./swiftMembers.ts";
import { swiftCode } from "./swiftText.ts";

const KIT = "apps/ios/Packages/TopsetKit/";

/** The Swift a person writes, which the checks read; `pnpm gen` writes the rest. */
export const KIT_CODE = /^apps\/ios\/Packages\/TopsetKit\/(?:Sources|Tests)\/(?!.*\/Generated\/).*\.swift$/;

export interface SwiftFile {
  readonly file: string;
  readonly module: string;
  readonly code: string;
  /** Every name in the code. */
  readonly words: ReadonlySet<string>;
  readonly members: readonly SwiftMember[];
  /** Modules whose members the file may use: its own and those it imports. */
  readonly imports: ReadonlySet<string>;
  /** Modules whose internal members it may use too: its own and those it imports with @testable. */
  readonly inside: ReadonlySet<string>;
}

export interface Declared extends SwiftMember {
  readonly file: string;
  readonly module: string;
}

/** Everything the package declares, by name, and the types' members by the type's name. */
export interface Package {
  readonly byName: ReadonlyMap<string, readonly Declared[]>;
  readonly byOwner: ReadonlyMap<string, readonly Declared[]>;
  /** The types' members by the type's full name, "WeekStacks.Peg", so two types called Peg stay apart. */
  readonly byPath: ReadonlyMap<string, readonly Declared[]>;
}

const IMPORT = /^[ \t]*(@testable )?(?:public |internal )?import (?:(?:struct|class|enum|func) )?(\w+)/gm;

function readFile(file: string, text: string): SwiftFile {
  const [, module = ""] = file.slice(KIT.length).split("/");
  const code = swiftCode(text);
  const imported = [...code.matchAll(IMPORT)];
  const testable = imported.filter((match) => match[1] !== undefined);
  return {
    file,
    module,
    code: code.replaceAll(IMPORT, ""),
    words: new Set(code.replaceAll(IMPORT, "").match(/\w+/g)),
    members: swiftMembers(text),
    imports: new Set([module, ...imported.map((match) => match[2] ?? "")]),
    inside: new Set([module, ...testable.map((match) => match[2] ?? "")]),
  };
}

function groupBy(all: readonly Declared[], key: (member: Declared) => string | null): Map<string, Declared[]> {
  const groups = new Map<string, Declared[]>();
  for (const member of all) {
    const name = key(member);
    if (name !== null) {
      groups.set(name, [...(groups.get(name) ?? []), member]);
    }
  }
  return groups;
}

export const canUse = (file: SwiftFile, member: Declared): boolean =>
  member.isPrivate
    ? member.file === file.file
    : file.inside.has(member.module) || (member.isPublic && file.imports.has(member.module));

export interface Sources {
  readonly swift: readonly SwiftFile[];
  readonly all: Package;
}

export function readSources(files: readonly string[], read: (file: string) => string): Sources {
  const swift = files
    .filter((file) => file.startsWith(KIT) && file.endsWith(".swift"))
    .map((file) => readFile(file, read(file)));
  const declared = swift.flatMap(({ file, module, members }) => members.map((member) => ({ ...member, file, module })));
  return {
    swift,
    all: {
      byName: groupBy(declared, (member) => member.name),
      byOwner: groupBy(declared, (member) => member.owner),
      byPath: groupBy(declared, (member) => member.path),
    },
  };
}
