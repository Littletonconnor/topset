# Topset

An iPhone strength-training log (SwiftUI) with a TypeScript API and MCP
server, so people's own AIs can read their training and propose programs.
One repo holds both halves.

## Done

A change is finished when `pnpm verify` passes from the repo root with no
errors and no warnings. Turborepo runs `verify` in every package the change
touches.

## Rules

- When a test fails, fix the code. Change a test only when the intended
  behaviour changed, and say so in the commit, because a test edited to pass
  hides the bug it found.
- Never hand-edit a generated file, because the next generate erases it.
  `packages/catalog/exercises.json` and `exercises.csv` come from
  `packages/catalog/build.py`.
  `packages/schema/openapi.json` and `mcp-tools.json` come from `pnpm gen`.
- Pounds only, `load × reps @ RPE`, in anything a user reads.
- Start new code inside the package that uses it. Move it to a shared
  package only when a second package needs it.
- Write an RFC in `rfc/` before adding a dependency, a folder, a Swift target
  or a step in `verify`, because those are hard to undo. `rfc/AGENTS.md` says
  how.

## Layout

- `packages/training/`: the training math (e1RM, volume, readiness,
  progression). Pure TypeScript, shared JSON fixtures. Read its `AGENTS.md`.
- `packages/catalog/`: the 332-exercise seed catalog.
- `packages/schema/`: the Zod contract for every entity and MCP tool;
  `pnpm gen` writes `openapi.json` and `mcp-tools.json` from it. Read its
  `AGENTS.md`.
- `apps/ios/`: the iPhone app (SwiftUI, SwiftData). Read its `AGENTS.md`.
- `apps/api/`: the API and MCP server go here; it does not exist yet.

## Tooling

- Node from `.nvmrc`, pnpm from `packageManager` in `package.json` (run
  `corepack enable` once).
- `pnpm install`, then `pnpm verify` or `pnpm test`.
- oxfmt formats the whole repo from the root (`.oxfmtrc.json`, 120 columns).
  Run `pnpm format` before committing; `pnpm verify` starts with
  `pnpm format:check` and fails on any unformatted file. Generated files and
  the hand-aligned `packages/training/fixtures/*.json` are ignored.
