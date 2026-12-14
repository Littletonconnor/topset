// Reads the targets out of TopsetKit's Package.swift. The repository's
// manifests declare each target as `.target(name: "X", dependencies: [...])`,
// so a text read is enough and works on Linux, where `swift package
// dump-package` is not installed. Every kind of target is read, so a target
// declared another way still meets the layer check, except a `.binaryTarget`:
// that is a prebuilt framework from outside the repository, so, like a
// `.product(...)` from another package, it is neither a target here nor a
// dependency between this package's targets.

export interface SwiftTarget {
  readonly name: string;
  readonly dependencies: readonly string[];
  readonly test: boolean;
}

/** The text from an opening parenthesis to its matching close. */
export function callBody(text: string, open: number): string {
  let depth = 0;
  for (let i = open; i < text.length; i += 1) {
    if (text[i] === "(") {
      depth += 1;
    }
    if (text[i] === ")") {
      depth -= 1;
    }
    if (depth === 0) {
      return text.slice(open + 1, i);
    }
  }
  return text.slice(open + 1);
}

/** Targets in this package that a target depends on. `.product(...)` entries come from other packages and are skipped. */
function dependencyNames(body: string): string[] {
  const list = /dependencies:\s*\[([^\]]*)\]/.exec(body)?.[1] ?? "";
  const local = list.replaceAll(/\.product\([^)]*\)/g, "");
  return [...local.matchAll(/"([^"]+)"/g)].map((match) => match[1] ?? "");
}

const TARGET_KINDS = /\.(target|testTarget|executableTarget|macro|plugin|binaryTarget|systemLibrary)\(/g;

export function parsePackageSwift(text: string): SwiftTarget[] {
  const declared: (SwiftTarget & { readonly binary: boolean })[] = [];
  let end = 0;
  for (const match of text.matchAll(TARGET_KINDS)) {
    // A `.target(name:)` inside a dependency list is a reference, not a declaration.
    if (match.index < end) {
      continue;
    }
    const open = match.index + match[0].length - 1;
    const body = callBody(text, open);
    end = open + body.length + 2;
    const name = /name:\s*"([^"]+)"/.exec(body)?.[1];
    if (name !== undefined) {
      declared.push({
        name,
        dependencies: dependencyNames(body),
        test: match[1] === "testTarget",
        binary: match[1] === "binaryTarget",
      });
    }
  }
  const binaries = new Set(declared.filter((target) => target.binary).map((target) => target.name));
  return declared
    .filter((target) => !target.binary)
    .map(({ name, dependencies, test }) => ({
      name,
      dependencies: dependencies.filter((dependency) => !binaries.has(dependency)),
      test,
    }));
}
