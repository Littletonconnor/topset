# @topset/schema

The one definition of Topset's data. Every entity on the canvas "Data & MCP
contracts" page, every typed id, and the input and output of all 18 MCP tools
are Zod schemas here. Everything else is generated from them:

```
packages/schema (Zod)
  ├─ openapi.json     → Swift Contracts + APIClient (swift-openapi-generator)
  ├─ mcp-tools.json   → what an AI client sees for each tool
  └─ (later) SwiftData @Model classes and Swift typed ids, by our own generator
```

`pnpm gen` writes `openapi.json` and `mcp-tools.json`. `pnpm verify` runs
`gen:check`, which fails if either is stale.

## How the Swift side will use this

Swift can't read Zod, so the bridge is OpenAPI: a standard JSON description of
an API's data shapes. Apple's
[swift-openapi-generator](https://github.com/apple/swift-openapi-generator)
reads `openapi.json` and writes plain Swift `struct`s and `enum`s that know how
to decode the API's JSON (`Codable`), plus a typed HTTP client.

- A Zod object such as `Session` becomes a Swift `struct Session` with
  camelCase properties (`localDate` for `local_date`).
- A tagged union such as `Target` (`kind: "load" | "rpe" | …`) becomes a Swift
  `enum` with one case per kind. `openapi.json` carries a `discriminator` for
  each one, so Swift picks the case from `kind` instead of trying each in turn.
  That is why each variant (`TargetLoad`, `TargetRpe`, …) is registered by name
  in `src/contract.ts`.
- Apple's default runs the generator at build time inside Xcode. RFC 0009
  departs from that: `pnpm gen` runs its command-line tool and the Swift output
  is committed, so agents and reviewers can read it. That step is added when
  `apps/ios` has its `Contracts` and `APIClient` targets to write into.
- Nullable fields become Swift Optionals (`programId: ProgramID?`). Zod writes
  them as `anyOf: [X, null]`, which Apple's generator silently drops, so
  `scripts/gen.ts` rewrites them into forms it reads. Checked on 3 Dec 2026
  with swift-openapi-generator at its latest `main`: `openapi.json` generates
  without warnings, the Swift compiles, and it decodes the Session, Proposal,
  ProgramVersion, Athlete and Gym fixtures.
- OpenAPI has no idea of a branded string, so `SessionID` arrives in Swift as
  a plain `String` alias. Real Swift typed ids (`struct SessionID`), which stop
  a session id going where a program id belongs, come from the SwiftData model
  generator, as RFC 0009 plans.

## Where this departs from the canvas

The canvas is the spec. These are the places the schema had to choose:

- **Equipment names** follow the catalog (`pullup_bar`, `squat_rack`,
  `smith_machine`), not the canvas samples (`pull_up_bar`, `rack`, `smith`).
- **Id prefixes** the canvas didn't name: `ath` Athlete, `stg` Settings,
  `gym` Gym, `met` Metric, `src` DataSource. NextTarget (one per program and
  slot) and Readiness (one per day) have no id of their own.
- **Order is array order.** Days and prescriptions have no `position` field;
  their place in the array is their position.
- **Sync fields on every row**, nested ones too: sets and session exercises
  carry `rev`, `updated_at` and `deleted_at`.
- **Proposal is a tagged union** on `kind`, so `payload` is typed per kind
  (ProgramSpec, ProgramChange or SessionAdjustment).
- **Diff item kinds** are a fixed list (`swapped`, `deload_changed`, `sets`
  and the rest), derived from the change and adjust ops.
- **PRs in `get_training_summary`** name the exercise as `{id, name}`, per the
  "names with ids" rule, where the sample had a bare name.
- **`get_program` always lists every slot.** The sample collapsed three days
  to a count to save space.
- **Settings.notify** splits the reminder into `reminder` and `reminder_time`.
- **Athlete.sex** is `female`, `male` or `other`, optional.
- **DataSource tokens** are server-only and not in the contract.
- **`openapi.json` has no paths yet.** The API adds its routes when it exists.
