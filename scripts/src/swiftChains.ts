// SwiftUI's modifiers on one view are one expression to the compiler. AppTabs had 29 and built; the 30th stopped the
// Mac build with "unable to type-check this expression in reasonable time". Linux's stand-ins are simpler and pass it.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const MOST = 20;

export function checkSwiftChains({ swift }: Sources): Problem[] {
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap(({ file, code }) =>
      chainLengths(code)
        .filter((length) => length > MOST)
        .map((length) => ({
          file,
          message: `${length} modifiers in one chain, and the Mac build gives up near 30. Keep it to ${MOST}: move the first ones and their view to a property of their own.`,
        })),
    );
}

/** How many lines of each chain start with a dot at one indent. What a modifier holds is indented further. */
function chainLengths(code: string): number[] {
  const done: number[] = [];
  const open = new Map<number, number>();
  for (const line of code.split("\n").filter((text) => text.trim() !== "")) {
    const indent = line.search(/\S/);
    const text = line.trim();
    for (const [at, length] of open) {
      if (at > indent || (at === indent && !/^[.})\]]/.test(text))) {
        done.push(length);
        open.delete(at);
      }
    }
    if (text.startsWith(".")) {
      open.set(indent, (open.get(indent) ?? 0) + 1);
    }
  }
  return [...done, ...open.values()];
}
