// Nothing of the lifter's lives only on the phone: every name the app saves
// something under in UserDefaults is listed in KeptKeys.swift, as the
// lifter's own, which goes to their account, or as about this phone alone.
import type { Problem } from "./problem.ts";

const LIST = "apps/ios/Packages/TopsetKit/Sources/Store/KeptKeys.swift";
const SOURCES = "apps/ios/Packages/TopsetKit/Sources/";
/** Files on the watch and in the widgets keep nothing in the app's own settings. */
const ELSEWHERE = ["Watch/", "Widgets/"] as const;

/** `static let key = "x"`, `static func openedKey(…) -> String { "x\(id)" }`, `var key: String { "x" }`, `@AppStorage("x")`, `forKey: "x"`. */
const NAMES = [
  /\bstatic let \w*[kK]ey(?:: String)? = "([^"\\]+)"/g,
  /\bfunc \w*[kK]ey\([^)]*\) -> String \{\s*"([^"\\]+)/g,
  /\bvar \w*[kK]ey: String \{\s*"([^"\\]+)/g,
  /@AppStorage\("([^"\\]+)"\)/g,
  /\bforKey: "([^"\\]+)"/g,
] as const;

const named = (text: string, pattern: RegExp): string[] =>
  [...text.matchAll(pattern)].flatMap(([, name]) => name ?? []);

export function checkKeptKeys(files: readonly string[], read: (file: string) => string): Problem[] {
  if (!files.includes(LIST)) {
    return [];
  }
  const listed = named(read(LIST), /"([^"\\]+)"/g);
  const known = (name: string) =>
    listed.some((entry) => entry === name || (entry.endsWith(".") && name.startsWith(entry)));
  return files
    .filter((file) => file.startsWith(SOURCES) && file.endsWith(".swift") && file !== LIST)
    .filter((file) => !ELSEWHERE.some((folder) => file.startsWith(`${SOURCES}${folder}`)))
    .flatMap((file) => {
      const text = read(file);
      if (!/UserDefaults|AppStorage|defaults\b/.test(text)) {
        return [];
      }
      return NAMES.flatMap((pattern) => named(text, pattern))
        .filter((name) => !known(name))
        .map((name) => ({
          file,
          message: `"${name}" is saved on the phone but not listed in ${LIST}. Add it to training or choices so it stays with the lifter's account, or to phoneOnly when it is about this iPhone.`,
        }));
    });
}
