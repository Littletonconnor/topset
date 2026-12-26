// A font or style written `.topsetTitle2` is one the package declares. On Linux
// nothing says so for a file that imports SwiftUI.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const STYLE = /\.(topset[A-Z]\w*)/g;

export function checkSwiftStyles({ swift, all }: Sources): Problem[] {
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap(({ file, code }) =>
      [...new Set([...code.matchAll(STYLE)].map((match) => match[1] ?? ""))]
        .filter((name) => !all.byName.has(name))
        .map((name) => ({
          file,
          message: `Nothing declares .${name}; the fonts are in DesignSystem's Font+Topset.swift. The Mac build refuses it.`,
        })),
    );
}
