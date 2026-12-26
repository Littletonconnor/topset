// Topset's own fonts are used as `.font(.topsetTitle2)`, and Apple's `Font`
// has too many other members to know a wrong name by itself. The prefix tells:
// a name that starts with `topset` is declared in the package or doesn't build.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

export function checkSwiftFonts({ swift, all }: Sources): Problem[] {
  const known = [...all.byName.keys()].filter((name) => /^topset[A-Z]/.test(name));
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap(({ file, code }) =>
      [...new Set(code.match(/(?<=\.)topset[A-Z]\w*/g))]
        .filter((name) => !known.includes(name))
        .map((name) => ({
          file,
          message: `Nothing in TopsetKit is called .${name}. The Mac build refuses it. There is ${known.filter((each) => each.startsWith(name)).join(", ") || known.join(", ")}.`,
        })),
    );
}
