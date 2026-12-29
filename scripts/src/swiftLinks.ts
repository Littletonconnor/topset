// A stack keeps the screens opened by value under a screen that a link holds
// itself (`NavigationLink { Screen() } label: …`). A value link on that screen
// then opens its page underneath, out of sight, and each tap buries another.
// So a screen that links by value, itself or through a view it draws, is
// opened by value too. A page opened from state, `navigationDestination(item:)`
// or `(isPresented:)`, is held the same way. Nothing in the compiler says so.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources, SwiftFile } from "./swiftSource.ts";

const HOLDS_SCREEN = /\bNavigationLink\s*\{\s*(\w+)|\bNavigationLink\(destination:\s*(\w+)/g;
const FROM_STATE = /\.navigationDestination\((?:item|isPresented):[^{]*\{/g;
const FUNCTION = /\bfunc (\w+)\([^{]*\{/g;
const BY_VALUE = /\bNavigationLink\((?:"[^"]*",\s*)?value:|\bopens:\s*\.page\b/;
/** Draws a link with whatever value a feature hands it, so the feature's file is the one that links. */
const DRAWS_LINKS = "/Sources/DesignSystem/";
const OWN_STACK = /\bNavigationStack\b/;
const VIEW = /^(?:[\w@]+ )*struct (\w+)(?:<[^{]*?>)?\s*:[^{]*\b(?:View|ViewModifier)\b/gm;

/** Each view's name and the file that declares it. One inside another type is apart: many types have a Sky or a Row. */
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
    if (BY_VALUE.test(file.code) && !file.file.includes(DRAWS_LINKS)) {
      return file;
    }
    waiting.push(...[...file.words].map((word) => declared.get(word)));
  }
  return null;
}

/** The code from the brace that ends before `start` to the one that closes it. */
function block(code: string, start: number): string {
  let depth = 1;
  let end = start;
  while (depth > 0 && end < code.length) {
    depth += { "{": 1, "}": -1 }[code[end] ?? ""] ?? 0;
    end += 1;
  }
  return code.slice(start, end);
}

/** The names called in `text`: the views it draws and the functions it runs. */
function named(text: string): string[] {
  return text.match(/\b\w+(?=\()/g) ?? [];
}

/** The screens a file opens from state, named there or in a function of its folder. */
function openedFromState(
  { file, code }: SwiftFile,
  sources: readonly SwiftFile[],
  declared: ReadonlyMap<string, SwiftFile>,
): string[] {
  const folder = file.slice(0, file.lastIndexOf("/"));
  const near = sources.filter((source) => source.file.startsWith(`${folder}/`));
  return [...code.matchAll(FROM_STATE)]
    .flatMap((match) => named(block(code, match.index + match[0].length)))
    .flatMap((name) =>
      declared.has(name)
        ? [name]
        : near.flatMap((source) =>
            [...source.code.matchAll(FUNCTION)]
              .filter((match) => match[1] === name)
              .flatMap((match) => named(block(source.code, match.index + match[0].length))),
          ),
    )
    .filter((name) => declared.has(name));
}

export function checkSwiftLinks({ swift }: Sources): Problem[] {
  const sources = swift.filter(({ file }) => KIT_CODE.test(file) && file.includes("/Sources/"));
  const declared = views(sources);
  return sources.flatMap((source) => {
    const links = [...source.code.matchAll(HOLDS_SCREEN)].map(([, held, destination]) => held ?? destination ?? "");
    const pages = openedFromState(source, sources, declared);
    return [
      ...links.map((screen) => ({ what: "This link holds", screen })),
      ...pages.map((screen) => ({ what: "This page opens from state", screen })),
    ].flatMap(({ what, screen }) => {
      const linking = linkingByValue(screen, declared);
      return linking === null
        ? []
        : [
            {
              file: source.file,
              message: `${what} ${screen}, which links by value (${linking.file.split("/").at(-1) ?? ""}), so its pages would open underneath it. Open ${screen} by value too: NavigationLink(value:) and a navigationDestination(for:) on the stack.`,
            },
          ];
    });
  });
}
