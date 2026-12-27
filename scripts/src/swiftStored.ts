// SwiftData saves a model's property by asking its type to encode itself. A type
// that writes its own `encode(to:)` crashes there, on the phone, at the first
// save: the compiler accepts it, and so does every test that never saves. Such a
// record is kept as Data, with a computed property that reads and writes it.
import type { Problem } from "./problem.ts";
import type { Sources } from "./swiftSource.ts";

const MODEL = /@Model\b/;
const STORED =
  /^[ \t]*(?:public |private |internal |private\(set\) |public private\(set\) )*var (\w+): ([^\n={]+?)(?: = [^\n]+)?$/gm;
const OWN_CODING = /\b(?:struct|enum|extension) (\w+)\b[^{]*\{(?:(?!\n\})[\s\S])*?\bfunc encode\(to /g;

export function checkStoredCodables({ swift }: Sources): Problem[] {
  const own = new Set(swift.flatMap(({ code }) => [...code.matchAll(OWN_CODING)].map(([, name = ""]) => name)));
  return swift
    .filter(({ file, code }) => file.includes("/Sources/") && MODEL.test(code))
    .flatMap(({ file, code }) =>
      [...code.matchAll(STORED)].flatMap(([, property = "", type = ""]) => {
        const found = (type.match(/\w+/g) ?? []).find((name) => own.has(name));
        return found === undefined
          ? []
          : [
              {
                file,
                message: `SwiftData crashes saving \`${property}\`: ${found} writes its own encode(to:). Store it as Data? and read it through a computed property.`,
              },
            ];
      }),
    );
}
