import { describe, expect, test } from "vitest";
import { checkAgents, pnpmCommand } from "./agents.ts";
import type { AgentsContext } from "./agents.ts";

function context(files: Record<string, string>, existing: string[] = []): AgentsContext {
  return {
    files: Object.keys(files),
    read: (file) => files[file] ?? "",
    exists: (file) => file in files || existing.includes(file),
    knownCommand: (_file, name) => ["verify", "gen", "vitest"].includes(name),
  };
}

const messages = (ctx: AgentsContext) => checkAgents(ctx).map((problem) => problem.message);

describe("checkAgents", () => {
  test("accepts a short guide with real paths, commands and links", () => {
    const guide = "Run `pnpm verify`.\n\nSee `packages/training/` and [the RFCs](rfc/AGENTS.md).\n";
    const ctx = context({ "AGENTS.md": guide, "CLAUDE.md": "@AGENTS.md\n", "rfc/AGENTS.md": "# RFCs\n" }, [
      "packages/training",
    ]);
    expect(messages(ctx)).toEqual([]);
  });

  test("resolves a path relative to the guide's own folder", () => {
    const ctx = context({ "apps/ios/AGENTS.md": "`Topset/` holds `@main`.", "apps/ios/Topset/A.swift": "" }, [
      "apps/ios/Topset",
    ]);
    expect(messages(ctx)).toEqual([]);
  });

  test("rejects a long guide, a dead path, an unknown command, a dead link and shouting", () => {
    const guide = [
      "You MUST run `pnpm lintall`.",
      "Read `packages/gone/README.md` and [this](docs/gone.md).",
      ...Array.from({ length: 150 }, () => ""),
    ].join("\n");
    expect(messages(context({ "AGENTS.md": guide }))).toHaveLength(5);
  });

  test("ignores code fences, placeholders and words in code spans", () => {
    const guide = "```sh\npnpm nothing\n```\n`test/<file>` and `NEVER` in code are fine.\n";
    expect(messages(context({ "AGENTS.md": guide }))).toEqual([]);
  });

  test("rejects other instruction formats and a CLAUDE.md that does more than import", () => {
    const ctx = context({ "AGENTS.md": "", ".cursorrules": "x", "CLAUDE.md": "@AGENTS.md\nAlso do this." });
    expect(messages(ctx)).toHaveLength(2);
  });
});

describe("pnpmCommand", () => {
  test("finds the command after workspace flags, run and exec", () => {
    expect(pnpmCommand("pnpm verify")).toBe("verify");
    expect(pnpmCommand("pnpm --filter @topset/ios test")).toBe("test");
    expect(pnpmCommand("pnpm exec vitest run test/a.test.ts")).toBe("vitest");
    expect(pnpmCommand("pnpm run gen")).toBe("gen");
  });
});
