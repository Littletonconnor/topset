# packages/schema

The Zod contract. Every entity, typed id and MCP tool shape is defined here
once; the API parses with it, and `openapi.json`, `mcp-tools.json` and the
Swift types are generated from it. README.md explains how the pieces fit.

## Rules

- Field names and limits are the contract. Changing one is a contract change:
  say so in the commit, and keep old payloads parsing (RFC 0009, part 4).
- Loads are pounds at full precision, in fields ending `_lb`, whatever unit
  the lifter reads (`Settings.units`). Distance is `distance_m`.
  RPE is a whole number from 6 to 10, or null for not logged.
- Ids are branded: `SessionID`, `ProgramID` and so on, prefix plus ULID.
  Exercises use the catalog slug, or `cx_` plus a ULID.
- Keys are never dropped: use `.nullable()` for "not set". Use `.optional()`
  only for inputs a caller may leave out.
- Build patches from `PrescriptionFields`, never from `Prescription`: Zod fills
  defaults inside `.partial()`, which would reset fields a patch left out.
- A schema the phone or API names gets an entry in `src/contract.ts`. So does
  each variant of a tagged union, so Swift gets a named case for it.
- The vocabularies in `src/vocab.ts` and `src/equipment.ts` mirror `packages/catalog`; a test fails
  if they drift. Change the catalog first.
- Never hand-edit `openapi.json` or `mcp-tools.json`. Run `pnpm gen`.
- `fixtures/releasedApi/<version>.json` is the API as that app version knew it, never edited to pass
  `test/stillWorks.test.ts`: add to the contract, keep what is there. When the app's version goes up, copy
  `openapi.json` there under it. To drop a version nobody runs, raise `OLDEST_BUILD` in
  `apps/api/src/services/features.ts`, then delete its file.
- Every contract change adds a fixture: `fixtures/valid/<Name>/` must parse,
  `fixtures/invalid/<Name>/` holds `{why, input}` and must fail. `<Name>` is a
  key of `NAMED_SCHEMAS`, or `tools/<tool>.input` / `tools/<tool>.output`.
- Files under 200 lines, functions under 60. `src/vocab.ts` is data and exempt.

## Commands

- `pnpm gen`: rewrite `openapi.json` and `mcp-tools.json`.
- `pnpm verify`: typecheck, lint, `gen:check`, tests.
- `pnpm vitest run test/<file>`: one test file.

## Where things live

- `src/` one file per group on the canvas: `athlete`, `exercise`, `program`,
  `changes`, `log`, `notes`, `body`, `audit`, `feedback`; shared `primitives`, `ids`,
  `attribution`. No index file: import from the file that defines a name.
- `src/mcp/` tool inputs and outputs, `envelope.ts` for the shapes every tool
  shares, `toolContract.ts` what one tool promises, `tools.ts` the list of
  every one (`developerTools.ts` the ones only the developer sees), and `prompts.ts` and `resources.ts`,
  the nine prompts and five resources.
- `scripts/gen.ts` the generator. `test/` fixture runner and contract tests.
