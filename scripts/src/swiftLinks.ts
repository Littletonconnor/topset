// A stack keeps the screens opened by value under a screen that a link holds
// itself (`NavigationLink { Screen() } label: …`). A value link on that screen
// then opens its page underneath, out of sight, and each tap buries another.
// So a screen that links by value, itself or through a view it draws, is
// opened by value too. Nothing in the compiler says so.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources, SwiftFile } from "./swiftSource.ts";

const HOLDS_SCREEN = /\bNavigationLink\s*\{\s*(\w+)|\bNavigationLink\(destination:\s*(\w+)/g;
const BY_VALUE = /\bNavigationLink\((?:"[^"]*",\s*)?value:/;
const OWN_STACK = /\bNavigationStack\b/;
const VIEW = /\bstruct (\w+)(?:<[^{]*?>)?\s*:[^{]*\b(?:View|ViewModifier)\b/g;

/** Each view's name and the file that declares it. */
function views(swift: readonly SwiftFile[]): Map<string, SwiftFile> {
  return new Map(
    swift.flatMap((file) => [...file.code.matchAll(VIEW)].map(([, name = ""]): [string, SwiftFile] => [name, file])),
  );
}

/** The file that links by value among those `screen` draws, or null. A sheet with a stack of its own is apart. */
function linkingByValue(screen: string, declared: ReadonlyMap<string, SwiftFile>): SwiftFile | null {
  const seen = new Set<SwiftFile>();
  const waiting = [declared.get(screen)];
  for (const file of waiting) {
    if (file === undefined || seen.has(file) || OWN_STACK.test(file.code)) {
      continue;
    }
    seen.add(file);
    if (BY_VALUE.test(file.code)) {
      return file;
    }
    waiting.push(...[...file.words].map((word) => declared.get(word)));
  }
  return null;
}

export function checkSwiftLinks({ swift }: Sources): Problem[] {
  const sources = swift.filter(({ file }) => KIT_CODE.test(file) && file.includes("/Sources/"));
  const declared = views(sources);
  return sources.flatMap(({ file, code }) =>
    [...code.matchAll(HOLDS_SCREEN)].flatMap(([, held, destination]) => {
      const screen = held ?? destination ?? "";
      const linking = linkingByValue(screen, declared);
      return linking === null
        ? []
        : [
            {
              file,
              message: `This link holds ${screen}, which links by value (${linking.file.split("/").at(-1) ?? ""}), so its pages would open underneath it. Open ${screen} by value too: NavigationLink(value:) and a navigationDestination(for:) on the stack.`,
            },
          ];
    }),
  );
}
