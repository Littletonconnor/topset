// pnpm new:rfc <slug>: the next free number, copied from rfc/TEMPLATE.md
// (rfc/AGENTS.md, step 1).
import type { Plan } from "./scaffold.ts";

const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;

export function nextRfcNumber(files: readonly string[]): string {
  const numbers = files.flatMap((file) => {
    const match = /^rfc\/(\d{4})-/.exec(file);
    return match?.[1] === undefined ? [] : [Number(match[1])];
  });
  return String(Math.max(0, ...numbers) + 1).padStart(4, "0");
}

export function planRfc(slug: string, files: readonly string[], template: string): Plan {
  if (!SLUG.test(slug)) {
    throw new Error(`"${slug}" is not a slug. Use lowercase words joined by dashes: offline-sync.`);
  }
  const number = nextRfcNumber(files);
  const title = slug.replaceAll("-", " ").replace(/^[a-z]/, (letter) => letter.toUpperCase());
  const content = template.replace("# RFC NNNN: Title", `# RFC ${number}: ${title}`).replaceAll("NNNN", number);
  const path = `rfc/${number}-${slug}.md`;
  return {
    files: [{ path, content }],
    edits: [],
    next: [`Write ${path}: research first (rfc/AGENTS.md has the bar), then the proposal.`],
  };
}
