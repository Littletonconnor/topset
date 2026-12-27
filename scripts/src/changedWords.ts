// Words the app stops saying, still expected by what only a Mac runs: a test
// that waits for the old words, or a component's reviewed picture that shows
// them. Both build on Linux and fail in macOS CI. This compares the words in
// the app's Swift with those of the main commit the work started from.
import type { Problem } from "./problem.ts";
import { KIT_CODE } from "./swiftSource.ts";

const KIT = "apps/ios/Packages/TopsetKit/";
const GALLERY = /^apps\/ios\/Packages\/TopsetKit\/Sources\/DesignSystem\/ComponentGallery[^/]*\.swift$/;
const PICTURES = `${KIT}Tests/DesignSystemTests/Baselines/`;

export interface WordChange {
  /** Files that differ from the main commit, deleted ones included. */
  readonly changed: readonly string[];
  /** A changed file as main had it; "" when it is new. */
  readonly before: (file: string) => string;
}

/** Whole strings a person reads: "Fastest workout", never an id, a key or one with a value inside. */
function words(text: string): string[] {
  return [...text.replaceAll(/^\s*\/\/.*$/gm, "").matchAll(/"((?:[^"\\\n]|\\["n])*)"/g)]
    .map(([, said = ""]) => said)
    .filter((said) => /^[A-Z][a-z]+ \S/.test(said));
}

const isSource = (file: string): boolean => KIT_CODE.test(file) && file.startsWith(`${KIT}Sources/`);
const isTest = (file: string): boolean => KIT_CODE.test(file) && file.startsWith(`${KIT}Tests/`);

export function checkChangedWords(
  files: readonly string[],
  read: (file: string) => string,
  { changed, before }: WordChange,
): Problem[] {
  const had = new Map(changed.filter(isSource).map((file) => [file, words(before(file))]));
  if ([...had.values()].every((said) => said.length === 0)) {
    return [];
  }
  const now = new Set(files.filter(isSource).flatMap((file) => words(read(file))));
  const gone = new Set([...had.values()].flat().filter((said) => !now.has(said)));
  const tests = files.filter(isTest).flatMap((file) => {
    const text = read(file);
    return (
      [...new Set(words(text))]
        // A test that passes the words in, `result: "Top set"`, expects its own.
        .filter((said) => gone.has(said) && !text.includes(`: "${said}"`))
        .map((said) => ({
          file,
          message: `Expects "${said}", which this change takes out of the app. Give the test the new words.`,
        }))
    );
  });
  if (changed.some((file) => file.startsWith(PICTURES))) {
    return tests;
  }
  const gallery = [...had]
    .filter(([file]) => GALLERY.test(file))
    .flatMap(([file, said]) => {
      const kept = new Set(files.includes(file) ? words(read(file)) : []);
      return said
        .filter((each) => !kept.has(each))
        .map((each) => ({
          file,
          message: `No longer draws "${each}", so its reviewed picture is out of date. Delete that component's images in ${PICTURES}; macOS CI prints the new ones to commit.`,
        }));
    });
  return [...tests, ...gallery];
}
