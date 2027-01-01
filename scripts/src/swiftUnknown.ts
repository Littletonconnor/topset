// A type deleted while another file still makes one: the Mac build can't find
// it, and on Linux nothing says so. This finds each `Name(…)` that TopsetKit
// doesn't declare and Apple isn't known to: by its prefix (`UIImage`), or by
// name in APPLE_CALLS. When it is wrong, add the name there.
import { APPLE_CALLS } from "./appleCalls.ts";
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const MADE = /(?<![\w.\\@#])([A-Z]\w*)\(/g;
const APPLE_PREFIX = /^(?:AS|AV|AX|CA|CB|CF|CG|CH|CI|CL|CM|HK|HTTP|LP|MK|NS|NW|OS|Sec|SIMD|UI|UN|URL|WK)[A-Z\d]?\w*$/;
const TYPEALIAS = /\b(?:typealias|associatedtype) (\w+)/g;
const GENERIC = /<([^<>()]*)>/g;

/** The placeholders a file names in angle brackets, `Content` in `struct Card<Content: View>`. */
function generics(code: string): Set<string> {
  return new Set([...code.matchAll(GENERIC)].flatMap(([, inside = ""]) => inside.match(/\w+/g) ?? []));
}

export function checkSwiftUnknown({ swift, all }: Sources): Problem[] {
  const aliases = new Set(swift.flatMap(({ code }) => [...code.matchAll(TYPEALIAS)].map(([, name = ""]) => name)));
  const known = (name: string): boolean =>
    all.byName.has(name) || aliases.has(name) || APPLE_CALLS.has(name) || APPLE_PREFIX.test(name);
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap(({ file, code }) => {
      const placeholders = generics(code);
      return [...new Set([...code.matchAll(MADE)].map(([, name = ""]) => name))]
        .filter((name) => !known(name) && !placeholders.has(name))
        .map((name) => ({
          file,
          message: `${name} is declared nowhere in TopsetKit. If it is Apple's, add it to scripts/src/appleCalls.ts.`,
        }));
    });
}
