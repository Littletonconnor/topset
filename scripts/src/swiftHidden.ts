// A property hides a function of the same name: inside its type, `timeText(8)`
// and `map(timeText)` then mean the property, and the Mac build stops there.
// On Linux nothing says so for a file that imports SwiftUI.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const FUNCTION = /^(?:(?:public|package|nonisolated|@\w+) )*func (\w+)/gm;
const PROPERTY =
  /^ {4}(?:@\w+(?:\([^)\n]*\))? )*(?:(?:public|package|private|fileprivate|static) )*(?:var|let) (\w+)/gm;
const USE = /(?<![.\w])(?<!func )(\w+)\(|\b(?:map|flatMap|compactMap)\((\w+)\)/g;

export function checkSwiftHidden({ swift }: Sources): Problem[] {
  const kit = swift.filter(({ file }) => KIT_CODE.test(file));
  const functions = new Set(kit.flatMap(({ code }) => [...code.matchAll(FUNCTION)].map((match) => match[1])));
  return kit.flatMap(({ file, code }) => {
    const used = new Set([...code.matchAll(USE)].map((match) => match[1] ?? match[2]));
    return [...new Set([...code.matchAll(PROPERTY)].map((match) => match[1] ?? ""))]
      .filter((name) => functions.has(name) && used.has(name))
      .map((name) => ({
        file,
        message: `The property ${name} hides the function ${name}() this file calls. Rename the property; the Mac build refuses it.`,
      }));
  });
}
