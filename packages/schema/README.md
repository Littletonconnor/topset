# @topset/schema

The contract between the iPhone app, the API and AI apps: every entity, route and MCP tool, defined once.

The definitions are [Zod](https://zod.dev) schemas. The API validates requests with them directly, and everything else that needs to know a shape is generated from them.

```mermaid
flowchart LR
  Zod["Zod schemas<br/>src/"] --> OpenAPI["openapi.json"]
  Zod --> Tools["mcp-tools.json"]
  Zod --> Models["Swift database models<br/>and routes"]
  OpenAPI --> Swift["Swift API types<br/>and client"]
```

| Generated                                                    | What reads it                                                  |
| ------------------------------------------------------------ | -------------------------------------------------------------- |
| [`openapi.json`](openapi.json)                               | Swift code generation, and anyone who needs the REST reference |
| [`mcp-tools.json`](mcp-tools.json)                           | People, to see each MCP tool as an AI app does                 |
| Swift types and client, in `Contracts` and `APIClient`       | The iPhone app, to talk to the API                             |
| Swift database models and routes, in `Store` and `APIClient` | The iPhone app, for the records it keeps                       |

All of it is committed, so a change to the contract shows its full effect in review.

## Usage

The package is private to this repository. Add `"@topset/schema": "workspace:*"` to a package's dependencies, then import from the file that defines a name. There is no index file.

```ts
import { Athlete } from "@topset/schema/athlete.ts";

const athlete = Athlete.parse(body); // throws when body does not match
```

## Changing the contract

1. Edit the schema in `src/`. A new entity starts from a [generator](../../scripts#generators). A new tool starts here, and a generator then adds its handler to the API.
2. Add a fixture. `fixtures/valid/<Name>/` holds examples that must parse. `fixtures/invalid/<Name>/` holds examples that must fail, each with the reason why.
3. Run `pnpm gen` from the repository root and commit what it writes.

`pnpm verify` fails when a generated file is out of date. Records written by older versions of the app must keep parsing.

## Conventions

- **Units.** Loads are pounds, in fields that end in `_lb`. Distances are meters, in `distance_m`. The app converts for display.
- **RPE** is a whole number from 6 to 10, or `null` when not logged.
- **Ids** are a prefix and a ULID, such as `ses_01JEB2W9K1C4F8T0V3M6Q7Z2HD`, and the phone creates them. TypeScript treats each kind as its own type, so a session id cannot be passed as a program id. Catalog exercises use a readable slug, such as `barbell-bench-press`.
- **Missing values** are `null`. A key is left out only where a caller may omit an input.
- **Order** is array order. Days and exercises have no position field.
- **Variants** carry a `kind` field, such as a target that is a load, an RPE or a time. Swift gets an enum with a case for each.

## MCP definitions

`src/mcp/` holds everything an AI app sees: 21 tools (one is for Topset's developers only), nine prompts and five `topset://` resources. The server that implements them is in [`apps/api`](../../apps/api).

## Layout

| Folder      | What it holds                                                             |
| ----------- | ------------------------------------------------------------------------- |
| `src/`      | One file per group of entities, plus `routes.ts`, the list of REST routes |
| `src/mcp/`  | MCP tools, prompts and resources                                          |
| `fixtures/` | Valid and invalid examples                                                |
| `scripts/`  | The generators behind `pnpm gen`                                          |
| `test/`     | The fixture runner and contract tests                                     |

## Commands

Run these from `packages/schema`:

| Command                       | What it does                                |
| ----------------------------- | ------------------------------------------- |
| `pnpm gen`                    | Rewrite this package's generated files      |
| `pnpm verify`                 | Types, lint, generated-file check and tests |
| `pnpm vitest run test/<file>` | One test file                               |

The conventions for changing this code are in [`AGENTS.md`](AGENTS.md).
