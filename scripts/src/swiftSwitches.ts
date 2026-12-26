// A switch names every case of its enum or has a default. Adding a case to an
// enum breaks each switch over it, often in another module, and on Linux
// nothing says so. This reads the cases each switch names, finds the one enum
// they can belong to, and reports the cases it leaves out.
import type { Problem } from "./problem.ts";
import { KIT_CODE, canUse } from "./swiftSource.ts";
import type { Declared, Sources, SwiftFile } from "./swiftSource.ts";

/** What is between the brace at `open` and the one that closes it, with what deeper braces hold left out. */
function outerText(code: string, open: number): string {
  let depth = 0;
  let text = "";
  for (let at = open; at < code.length; at += 1) {
    const each = code.charAt(at);
    depth += each === "{" ? 1 : 0;
    text += depth === 1 ? each : "";
    depth -= each === "}" ? 1 : 0;
    if (depth === 0) {
      return text;
    }
  }
  return text;
}

const PLAIN_CASE = /^\.(\w+)(?:\((?:[^()]|\([^()]*\))*\))?$/;

/** The cases a switch names, or null when it has a default or a pattern this can't read. */
function namedCases(body: string): string[] | null {
  if (/\bdefault\s*:/.test(body)) {
    return null;
  }
  const patterns = [...body.matchAll(/\bcase\s+((?:let\s+)?\.(?:[^:()]|\((?:[^()]|\([^()]*\))*\))+):|\bcase\b/g)];
  const names = patterns.flatMap(([, said]) =>
    said === undefined
      ? [null]
      : said
          .replace(/^let\s+/, "")
          .split(/,(?![^(]*\))/)
          .map((pattern) => PLAIN_CASE.exec(pattern.trim())?.[1] ?? null),
  );
  const read = names.filter((name) => name !== null);
  return read.length === names.length ? read : null;
}

function missingCases(file: SwiftFile, named: readonly string[], enums: readonly (readonly Declared[])[]) {
  const holding = enums.filter(
    (cases) =>
      cases.some((each) => canUse(file, each)) && named.every((name) => cases.some((each) => each.name === name)),
  );
  const [only] = holding;
  return only === undefined || holding.length > 1 ? [] : only.filter(({ name }) => !named.includes(name));
}

export function checkSwiftSwitches({ swift, all }: Sources): Problem[] {
  const enums = [...all.byPath.values()]
    .map((members) => members.filter(({ kind }) => kind === "case"))
    .filter((cases) => cases.length > 0);
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap((file) =>
      [...file.code.matchAll(/\bswitch\b[^{}\n]*\{/g)].flatMap((match): Problem[] => {
        const named = namedCases(outerText(file.code, match.index + match[0].length - 1));
        const missing = named === null || named.length === 0 ? [] : missingCases(file, named, enums);
        const [first] = missing;
        const names = missing.map(({ name }) => `.${name}`).join(", ");
        return first === undefined
          ? []
          : [
              {
                file: file.file,
                message: `A switch over ${first.path} leaves out ${names}. The Mac build refuses it.`,
              },
            ];
      }),
    );
}
