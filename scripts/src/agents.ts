// Keeps the instruction files short and true (RFC 0007, part 4): no guide over
// 150 lines, no path or pnpm command that does not exist, no shouted emphasis,
// one instruction format, and every CLAUDE.md only imports its AGENTS.md.
import { dirname, join, normalize } from "node:path";
import type { Problem } from "./problem.ts";

export interface AgentsContext {
  readonly files: readonly string[];
  readonly read: (file: string) => string;
  readonly exists: (file: string) => boolean;
  /** Whether `pnpm <name>` works from the folder of this AGENTS.md. */
  readonly knownCommand: (agentsFile: string, name: string) => boolean;
}

const MAX_LINES = 150;
const OTHER_FORMATS = [".cursorrules", ".windsurfrules", ".clinerules", ".github/copilot-instructions.md", "GEMINI.md"];
const SHOUTING = /\b(IMPORTANT|MUST|NEVER|ALWAYS|CRITICAL|REQUIRED)\b/;
const PNPM_FLAGS_WITH_VALUE = new Set(["--filter", "-F", "--dir", "-C"]);

/** Prose with fenced blocks removed, and the inline code spans that were in it. */
function split(text: string): { prose: string; spans: string[] } {
  const unfenced = text.replaceAll(/^```[\s\S]*?^```/gm, "");
  const spans = [...unfenced.matchAll(/`([^`\n]+)`/g)].map((match) => match[1] ?? "");
  return { prose: unfenced.replaceAll(/`[^`\n]+`/g, ""), spans };
}

/** The command `pnpm` would run, skipping workspace flags and `run` / `exec`. */
export function pnpmCommand(span: string): string | null {
  const words = span.split(/\s+/).slice(1);
  for (let i = 0; i < words.length; i += 1) {
    const word = words[i] ?? "";
    if (PNPM_FLAGS_WITH_VALUE.has(word)) {
      i += 1;
    } else if (!word.startsWith("-") && word !== "run" && word !== "exec") {
      return word;
    }
  }
  return null;
}

function looksLikePath(span: string): boolean {
  return span.includes("/") && !/[\s<>*…{}@:]/.test(span) && !span.startsWith("http");
}

function spanProblem(file: string, span: string, ctx: AgentsContext): string | null {
  if (span.startsWith("pnpm ")) {
    const name = pnpmCommand(span);
    return name === null || ctx.knownCommand(file, name) ? null : `\`${span}\`: no script or tool named ${name}.`;
  }
  if (!looksLikePath(span)) {
    return null;
  }
  const path = span.replace(/\/$/, "");
  const found = ctx.exists(path) || ctx.exists(normalize(join(dirname(file), path)));
  return found ? null : `\`${span}\` does not exist. Fix the path or delete the line.`;
}

function linkProblems(file: string, prose: string, ctx: AgentsContext): string[] {
  return [...prose.matchAll(/\]\(([^)\s]+)\)/g)]
    .map((match) => (match[1] ?? "").replace(/#.*$/, ""))
    .filter((target) => target !== "" && !/^[a-z]+:/.test(target))
    .filter((target) => !ctx.exists(normalize(join(dirname(file), target))))
    .map((target) => `The link ${target} does not resolve.`);
}

function guideProblems(file: string, ctx: AgentsContext): string[] {
  const text = ctx.read(file);
  const { prose, spans } = split(text);
  const lines = text.split("\n").length;
  const shout = SHOUTING.exec(prose)?.[1];
  return [
    ...(lines > MAX_LINES
      ? [`${lines} lines; keep it under ${MAX_LINES}. Push a rule into a check or a linked doc.`]
      : []),
    ...spans.flatMap((span) => spanProblem(file, span, ctx) ?? []),
    ...linkProblems(file, prose, ctx),
    ...(shout === undefined ? [] : [`"${shout}" in capitals. State the rule and its reason instead.`]),
  ];
}

function formatProblems(ctx: AgentsContext): Problem[] {
  const others = ctx.files
    .filter((file) => OTHER_FORMATS.some((name) => file === name || file.endsWith(`/${name}`)))
    .map((file) => ({ file, message: "Instructions live in AGENTS.md only. Move this there." }));
  const claude = ctx.files
    .filter((file) => file === "CLAUDE.md" || file.endsWith("/CLAUDE.md"))
    .filter((file) => ctx.read(file).trim() !== "@AGENTS.md")
    .map((file) => ({ file, message: 'A CLAUDE.md holds one line, "@AGENTS.md".' }));
  return [...others, ...claude];
}

export function checkAgents(ctx: AgentsContext): Problem[] {
  const guides = ctx.files.filter((file) => file === "AGENTS.md" || file.endsWith("/AGENTS.md"));
  const inGuides = guides.flatMap((file) =>
    guideProblems(file, ctx).map((message) => ({ file, message: `${message} (RFC 0007)` })),
  );
  return [...inGuides, ...formatProblems(ctx)];
}
