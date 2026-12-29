# @topset/scripts

The repository's own tooling: the checks behind `pnpm verify`, the code generators, and Topset's custom lint rules.

Formatters, linters and type checkers cover the usual ground. This package covers what they cannot: where each kind of file belongs, which layer may import which, and whether the app and the server still agree. Everything runs from the repository root with Node, and nothing here needs a build.

## Checks

| Command             | When to use it               | What it does                                                  |
| ------------------- | ---------------------------- | ------------------------------------------------------------- |
| `pnpm check <file>` | After each edit              | Formats one file, then runs its lint, types and related tests |
| `pnpm verify`       | Before each push             | Runs every check in the repository                            |
| `pnpm check:repo`   | On its own when needed       | Runs the repository-wide rules below                          |
| `pnpm check:agents` | After editing an `AGENTS.md` | Checks that its paths, commands and links are real            |
| `pnpm check:tests`  | After a full test run        | Fails if a package has fewer tests than before                |
| `pnpm format`       | Any time                     | Formats the whole repository                                  |
| `pnpm lint:swift`   | After Swift edits            | Runs SwiftLint                                                |

`pnpm verify` runs four steps and does not stop at the first failure: the format check, `check:repo`, each package's own `verify`, and `check:tests`. A summary at the end lists each result.

On Linux, the Swift tools run in the Docker image for the version in [`.swift-version`](../.swift-version). Start Docker first: without it `pnpm verify` fails rather than skip them.

### The pre-push hook

`pnpm install` turns on a Git hook. When `pnpm verify` passes, it records the exact content it passed on, and the hook refuses a push of anything else. Run `verify` last, after formatting.

### Joining main

A pull request with the `land` label joins `main` through [`land.yml`](../.github/workflows/land.yml), which runs `land.ts`. It merges the ready ones together, checks that exact commit on Linux and on a Mac, and moves `main` there only when everything passed. A change that fails is sent back with a comment.

### What `check:repo` covers

- **Structure:** each kind of file has one home, and each layer imports only what it may.
- **Swift imports:** each Swift file imports the modules whose members it uses. It answers in a second, before anything compiles.
- **Swift the Mac would refuse:** a file uses only what is public, or its own; a switch names every case; and a call passes what its function takes. These read text, not types, so they find most of these mistakes in a second; the compiler in `pnpm swift:test` finds the rest.
- **Work while a screen draws:** sorting, searching, formatting or reading the database in a SwiftUI `body` is counted, and the count may only fall.
- **Counts of one:** a number beside a plural word with no singular in sight ("1 workouts") is counted, and the count may only fall.
- **Records that can't be saved:** a SwiftData property whose type writes its own `encode(to:)` crashes on save, so it is refused.
- **No quiet exceptions:** no comments that disable a lint rule, and no growth in the number of lint overrides.
- **Versions:** dependencies are pinned, and the Swift and Xcode versions match.
- **Agreement:** the training fixtures run in both TypeScript and Swift, and each performance budget has a test.
- **Component pictures:** a change to a design system file asks for new reviewed pictures of the components it draws, or for `pnpm pictures:same <file>` when they look the same. Only a Mac can compare the pictures, and a stale one fails main and holds back server releases.
- **Product rules:** text a lifter reads follows the voice guide, and no code calls an AI model.
- **Deployment:** the API redeploys when a folder it depends on changes.
- **Instructions:** every `AGENTS.md` names real files and commands.

[`ratchets.json`](ratchets.json) holds counts that may move only one way: tests up, lint overrides and work while drawing down. `pnpm verify` updates it. Commit the change.

## Generators

Start new code from a generator. Each one writes the files in the right place, connects them to what needs to know about them, and prints what to do next.

| Command                           | What it creates                                                                  |
| --------------------------------- | -------------------------------------------------------------------------------- |
| `pnpm new:tool <name>`            | The handler, service and test case for an MCP tool already defined in the schema |
| `pnpm new:entity <Name> <prefix>` | A stored entity: its schema, id type, fixtures, table and migration              |
| `pnpm new:migration <slug>`       | An empty SQL migration, for changes Drizzle cannot generate                      |
| `pnpm new:feature <Name>`         | A feature target in the iPhone app                                               |
| `pnpm promote <path> <Target>`    | Moves a Swift file and its test to a target that others can import               |

## Custom lint rules

These run with the rest of Oxlint. Each is one file in `src/lint/` with a test beside it.

| Rule                       | What it requires                                                            |
| -------------------------- | --------------------------------------------------------------------------- |
| `caught-errors`            | A caught error is rethrown or logged, never swallowed                       |
| `contract-in-schema`       | Request and reply shapes live in `packages/schema`                          |
| `log-shape`                | Log messages are fixed phrases, and their fields never hold a lifter's data |
| `no-ambient-time`          | Code in `packages/` takes the time and random values as input               |
| `no-catch-all-names`       | No file or folder is called `utils`, `helpers` or similar                   |
| `service-caller`           | A service that reads the database takes the caller it acts for              |
| `weight-unit-from-setting` | Weights are formatted in the lifter's unit, never with a fixed `lb` or `kg` |

## Layout

| Path              | What it holds                                         |
| ----------------- | ----------------------------------------------------- |
| `*.ts`            | One file per command                                  |
| `src/`            | The checks, each with its test                        |
| `src/generators/` | The generators                                        |
| `src/lint/`       | The custom lint rules                                 |
| `hooks/`          | The pre-push hook                                     |
| `openapi/`        | The pinned version of Apple's Swift OpenAPI generator |

To work on this package, run `pnpm verify` from this folder. It runs the types, lint and tests of the checks themselves.
