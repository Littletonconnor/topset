// A tagged template that escapes every value it is given, so text from the
// server (exercise names, a proposal title the AI wrote) can never become
// markup. Only another `html` result passes through unescaped.

export class Html {
  readonly value: string;
  constructor(value: string) {
    this.value = value;
  }
  toString(): string {
    return this.value;
  }
}

type Part = Html | string | number | null | undefined | false | readonly Part[];

const ENTITIES: Readonly<Record<string, string>> = {
  "&": "&amp;",
  "<": "&lt;",
  ">": "&gt;",
  '"': "&quot;",
  "'": "&#39;",
};

export function escapeText(text: string): string {
  return text.replaceAll(/[&<>"']/g, (char) => ENTITIES[char] ?? char);
}

function render(part: Part): string {
  if (part instanceof Html) {
    return part.value;
  }
  if (Array.isArray(part)) {
    return part.map((item: Part) => render(item)).join("");
  }
  if (part === null || part === undefined || part === false) {
    return "";
  }
  return escapeText(String(part));
}

export function html(strings: TemplateStringsArray, ...parts: readonly Part[]): Html {
  let out = strings[0] ?? "";
  for (const [index, part] of parts.entries()) {
    out += render(part) + (strings[index + 1] ?? "");
  }
  return new Html(out);
}

/** A number for an SVG attribute: one decimal, no trailing zero. */
export function coord(value: number): string {
  return String(Math.round(value * 10) / 10);
}
