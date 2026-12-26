// Finds the values a file makes with `.init(…)` whose type is in a module it
// may not use: `figure: .init("1")` needs the module of the figure's type.
import { heldType } from "./swiftPaths.ts";
import { canUse } from "./swiftSource.ts";
import type { Declared, Package, SwiftFile } from "./swiftSource.ts";

/** `figure: .init(` or `found.figure == .init(`: the value is made by the type of the member it is given to. */
const MADE = /\b([a-z]\w*)\??(?::|\s*[!=]=)\s*\.init\(/g;

/** The initializers a file calls without the type's name, on a member whose type is in a module it may not use. */
export function refusedInits(file: SwiftFile, all: Package): Declared[] {
  return [...file.code.matchAll(MADE)].flatMap(([, name = ""]) => {
    // A common name such as `figure` is many types' member: only those the file names tell which is meant.
    const given = (all.byName.get(name) ?? []).filter(
      (member) => file.words.has(member.owner ?? "") && canUse(file, member),
    );
    const inits = given.map((member) => {
      const end = heldType(member, member.path, all);
      return end !== null && "type" in end
        ? (all.byPath.get(end.type) ?? []).filter(({ kind }) => kind === "init")
        : [];
    });
    // Where one member of that name takes a type the file may use, or one from outside the package, take that one.
    return inits.some((each) => each.length === 0 || each.some((init) => canUse(file, init)))
      ? []
      : inits.flatMap((each) => each.slice(0, 1)).slice(0, 1);
  });
}
