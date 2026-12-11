// Reads the targets out of TopsetKit's Package.swift. The repository's
// manifests declare each target as `.target(name: "X", dependencies: [...])`,
// so a text read is enough and works on Linux, where `swift package
// dump-package` is not installed. Every kind of target is read, so a target
// declared another way still meets the layer check.

export interface SwiftTarget {
  readonly name: string;
  readonly dependencies: readonly string[];
  readonly test: boolean;
}

/** The text from an opening parenthesis to its matching close. */
function callBody(text: string, open: number): string {
  let depth = 0;
  for (let i = open; i < text.length; i += 1) {
    if (text[i] === "(") depth += 1;
    if (text[i] === ")") depth -= 1;
    if (depth === 0) return text.slice(open + 1, i);
  }
  return text.slice(open + 1);
}

function dependencyNames(body: string): string[] {
  const list = /dependencies:\s*\[([^\]]*)\]/.exec(body)?.[1] ?? "";
  return [...list.matchAll(/"([^"]+)"/g)].map((match) => match[1] ?? "");
}

export function parsePackageSwift(text: string): SwiftTarget[] {
  const targets: SwiftTarget[] = [];
  for (const match of text.matchAll(
    /\.(target|testTarget|executableTarget|macro|plugin|binaryTarget|systemLibrary)\(/g,
  )) {
    const body = callBody(text, match.index + match[0].length - 1);
    const name = /name:\s*"([^"]+)"/.exec(body)?.[1];
    if (name !== undefined)
      targets.push({ name, dependencies: dependencyNames(body), test: match[1] === "testTarget" });
  }
  return targets;
}
