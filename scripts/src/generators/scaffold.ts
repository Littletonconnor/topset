// What a generator does, as data: files to create and lines to add to files
// that already exist. Generators build a plan; new.ts applies it. Keeping the
// plan pure lets each generator be tested without touching the disk.

export interface NewFile {
  readonly path: string;
  readonly content: string;
}

export type Edit =
  /** Adds `text` on the line before the one equal to `before` (trimmed). */
  | { readonly path: string; readonly before: string; readonly text: string }
  /** Adds `text` after the file's last import, or at the end of the file. */
  | { readonly path: string; readonly afterImports: true; readonly text: string }
  | { readonly path: string; readonly atEnd: true; readonly text: string }
  /** Replaces the one occurrence of `replace` with `text`. */
  | { readonly path: string; readonly replace: string; readonly text: string };

export interface Plan {
  readonly files: readonly NewFile[];
  readonly edits: readonly Edit[];
  /** What the agent does next, printed after the files are written. */
  readonly next: readonly string[];
  /** Name for the migration Drizzle Kit writes after the files land, when the plan adds a table. */
  readonly migration?: string;
}

/** get_training_summary → getTrainingSummary. */
export const camel = (name: string) => name.replaceAll(/[_-]([a-z0-9])/g, (_, letter: string) => letter.toUpperCase());
/** get_training_summary → GetTrainingSummary. */
export const pascal = (name: string) => camel(name).replace(/^[a-z]/, (letter) => letter.toUpperCase());
/** BodyMetric → body_metric, for table names. */
export const snake = (name: string) => name.replaceAll(/([a-z0-9])([A-Z])/g, "$1_$2").toLowerCase();
/** BodyMetric or get_training_summary → bodyMetric or getTrainingSummary, for file names. */
export const fileStem = (name: string) => camel(name).replace(/^[A-Z]/, (letter) => letter.toLowerCase());

function lastImportEnd(lines: readonly string[]): number {
  const start = lines.findLastIndex((line) => line.startsWith("import "));
  if (start === -1) {
    return -1;
  }
  const end = lines.findIndex((line, index) => index >= start && /;\s*$/.test(line));
  return end === -1 ? start : end;
}

/** The file's text with one edit applied. Throws naming the anchor when it is missing. */
export function applyEdit(source: string, edit: Edit): string {
  const lines = source.split("\n");
  if ("atEnd" in edit) {
    return `${source.replace(/\n*$/, "\n")}${edit.text}\n`;
  }
  if ("replace" in edit) {
    if (source.split(edit.replace).length !== 2) {
      throw new Error(`${edit.path} must hold "${edit.replace}" exactly once.`);
    }
    return source.replace(edit.replace, () => edit.text);
  }
  if ("afterImports" in edit) {
    const at = lastImportEnd(lines) + 1;
    return [...lines.slice(0, at), edit.text, ...lines.slice(at)].join("\n");
  }
  const at = lines.findIndex((line) => line.trim() === edit.before);
  if (at === -1) {
    throw new Error(`${edit.path} has no line "${edit.before}" to add above.`);
  }
  return [...lines.slice(0, at), edit.text, ...lines.slice(at)].join("\n");
}
