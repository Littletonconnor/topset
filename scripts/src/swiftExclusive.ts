// `record?.gain = gain(of: record)` writes to a value while it reads it, and
// the Mac build refuses it: work the new part out first, then set it. On
// Linux nothing says so for a file that imports SwiftUI.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const SET_THROUGH_OPTIONAL = /^[ \t]*(?:self\.)?(\w+)\?\.[\w.]+ = (.+)$/gm;

export function checkSwiftExclusive({ swift }: Sources): Problem[] {
  return swift
    .filter(({ file }) => KIT_CODE.test(file))
    .flatMap(({ file, code }) =>
      [...code.matchAll(SET_THROUGH_OPTIONAL)]
        .filter(([, name = "", value = ""]) => new RegExp(`(?<![.\\w])(?:self\\.)?${name}\\b(?!:)`).test(value))
        .map(([, name = ""]) => ({
          file,
          message: `${name} is read while it is being set through ${name}?. Work the new value out on its own line first; the Mac build refuses it.`,
        })),
    );
}
