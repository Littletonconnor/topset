// A property hides a function of the same name: inside its type, `timeText(8)`
// and `map(timeText)` then mean the property, and the Mac build stops there.
// A property that holds a closure can be called, so those are left alone. On Linux nothing says so for a file that imports SwiftUI.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const FUNCTION = /^(?:(?:public|package|nonisolated|@\w+) )*func (\w+)/gm;
const PROPERTY =
  /^ {4}(?:@\w+(?:\([^)\n]*\))? )*(?:(?:public|package|private|fileprivate|static) )*(?:var|let) (\w+)\b(?!:[^={\n]*->)/gm;
const TYPE = /^(?:[\w@]+ )*(?:struct|class|enum|actor|extension) (\w+)/m;
const USE = /(?<![.\w])(?<!func )(\w+)\(|\b(?:map|flatMap|compactMap)\((\w+)\)/g;

export function checkSwiftHidden({ swift }: Sources): Problem[] {
  const kit = swift.filter(({ file }) => KIT_CODE.test(file));
  const functions = new Set(kit.flatMap(({ code }) => [...code.matchAll(FUNCTION)].map((match) => match[1])));
  return kit.flatMap(({ file, code }) =>
    [...byType(code).values()].flatMap((body) => {
      const used = new Set([...body.matchAll(USE)].map((match) => match[1] ?? match[2]));
      return [...new Set([...body.matchAll(PROPERTY)].map((match) => match[1] ?? ""))]
        .filter((name) => functions.has(name) && used.has(name))
        .map((name) => ({
          file,
          message: `The property ${name} hides the function ${name}() its type calls. Rename the property; the Mac build refuses it.`,
        }));
    }),
  );
}

/** Each type's code in the file, its extensions included. */
function byType(code: string): Map<string, string> {
  const types = new Map<string, string>();
  for (const block of code.split(/^\}$/m)) {
    const name = TYPE.exec(block)?.[1];
    if (name !== undefined) {
      types.set(name, `${types.get(name) ?? ""}${block}\n`);
    }
  }
  return types;
}
