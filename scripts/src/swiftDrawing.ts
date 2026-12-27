// SwiftUI reads a view's `body`, and every property that `body` reads, again on
// each change, sometimes once a frame. Sorting, searching, fetching, parsing or
// formatting there repeats the work each time, on the thread that answers taps.
// It is the mistake reviews of this app found most often, and nothing in the
// compiler says so. This counts the places that do it. The count may only fall
// (scripts/ratchets.json), so a new one is refused and an old one stays until
// someone moves it.
import type { Problem } from "./problem.ts";
import { RATCHETS_FILE } from "./ratchets.ts";
import { callBody } from "./swiftPackage.ts";
import { KIT_CODE } from "./swiftSource.ts";
import type { Sources, SwiftFile } from "./swiftSource.ts";

const VIEW = /\bstruct \w+(?:<[^{]*?>)?\s*:[^{]*\b(?:View|ViewModifier|Widget|ToolbarContent|ChartContent)\b[^{]*\{/g;
const EXTENSION = /\bextension (\w+)[^{]*\{/g;
/** A value worked out when it is read, or a function that returns views. `static let` and stored values are made once. */
const READ =
  /^[ \t]*(?:@ViewBuilder\s+)?(?:private |fileprivate |public |nonisolated )*(?:var \w+: [^\n={]+|func [^\n{]*(?:\n[^\n{]*){0,6}-> some \w+) \{/gm;
/** What runs on a tap or a change, not while drawing. */
const ACTION =
  /(?:\bButton\((?:[^(){}]|\([^()]*\))*\)|\bButton|\.(?:onAppear|onDisappear|onChange|onTapGesture|onSubmit|onOpenURL|onReceive|task|refreshable|swipeActions|onLongPressGesture)(?:\((?:[^(){}]|\([^()]*\))*\))?|\b(?:action|onTap|perform|set|onDone|onPick):)\s*\{/g;
const WORK: readonly (readonly [RegExp, string])[] = [
  [/\.sorted(?:\(| \{)/g, "sorts"],
  [/\.formatted\(/g, "formats"],
  [/\w+Formatter\(|\bAttributedString\(markdown/g, "makes a formatter"],
  [/\bCatalog\.(?:search|alternatives)\(|\.localizedStandard\w+\(/g, "searches"],
  [/\.fetch(?:Count)?\(/g, "reads the database"],
  [/\bDictionary\(grouping:/g, "groups a list"],
];

export interface DrawingWork {
  readonly file: string;
  readonly line: number;
  readonly what: string;
}

/** The text between a brace and its match. */
const inside = (code: string, brace: number): string =>
  callBody(code.slice(brace).replaceAll(/[()]/g, " ").replaceAll("{", "(").replaceAll("}", ")"), 0);

/** The same text with what runs on a tap or a change blanked out, so places keep their line. */
function whileDrawing(code: string): string {
  let text = code;
  for (const match of code.matchAll(ACTION)) {
    const brace = match.index + match[0].length - 1;
    const { length } = inside(code, brace);
    const action = text.slice(brace + 1, brace + 1 + length);
    text = text.slice(0, brace + 1) + action.replaceAll(/[^\n]/g, " ") + text.slice(brace + 1 + length);
  }
  return text;
}

/** Where each view's code starts and ends, in the file that declares it and in the files that extend it. */
function viewSpans({ code }: SwiftFile, views: ReadonlySet<string>): (readonly [number, number])[] {
  const declared = [...code.matchAll(VIEW)];
  const extended = [...code.matchAll(EXTENSION)].filter(([, name = ""]) => views.has(name));
  return [...declared, ...extended].map((match) => {
    const brace = match.index + match[0].length - 1;
    return [brace, brace + inside(code, brace).length] as const;
  });
}

export function findDrawingWork({ swift }: Sources): DrawingWork[] {
  const app = swift.filter(({ file }) => KIT_CODE.test(file) && file.includes("/Sources/"));
  const views = new Set(
    app.flatMap(({ code }) => [...code.matchAll(VIEW)].map(([text]) => /struct (\w+)/.exec(text)?.[1] ?? "")),
  );
  return app.flatMap((file) => {
    const code = whileDrawing(file.code);
    const reads = viewSpans(file, views).flatMap(([start, end]) =>
      [...code.slice(start, end).matchAll(READ)].map((match) => {
        const brace = start + match.index + match[0].length - 1;
        return [brace, brace + inside(code, brace).length] as const;
      }),
    );
    const places = WORK.flatMap(([pattern, what]) =>
      [...code.matchAll(pattern)]
        .filter(({ index }) => reads.some(([start, end]) => index > start && index < end))
        .map(({ index }) => ({ file: file.file, line: code.slice(0, index).split("\n").length, what })),
    );
    return places.toSorted((one, other) => one.line - other.line);
  });
}

/** Each place in a file this work changed, when there are more places than the bar. */
export function checkDrawingWork(
  recorded: number,
  work: readonly DrawingWork[],
  changed: readonly string[],
): Problem[] {
  if (work.length <= recorded) {
    return [];
  }
  const touched = work.filter(({ file }) => changed.includes(file));
  return (touched.length === 0 ? work : touched).map(({ file, line, what }) => ({
    file: `${file}:${line}`,
    message:
      `This ${what} while SwiftUI draws, so it runs again on every change. Do it once where the value is made: in the ` +
      `model, an initializer, .task or .onChange. ${work.length} places do this and the bar is ${recorded} (drawingWork in ${RATCHETS_FILE}).`,
  }));
}
