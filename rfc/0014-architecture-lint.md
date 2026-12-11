# RFC 0014: Architecture lint

Status: Proposed.

## Summary

Many agents write code here at once, and a reviewer reads each diff without the context the agent had. A diff is fast to review when it looks like the rest of the code and when the rules about where code goes are already checked by a machine. [RFC 0004](0004-lint.md) set the policy: every rule named, errors only, no disable comments, messages that name the fix. It enabled the rules that catch definite bugs and escape hatches. It did not enable the rules that make one way of writing each thing the only way, and it left the project's own TypeScript rules to the layer imports alone.

This RFC adds three things under that same policy. First, the rest of the generic rules a strict type-checked config offers, including the consistency rules, most of which fix themselves. Second, import boundaries for libraries as well as layers: each library is used from the one folder that owns it, the training math imports nothing outside itself, and shipped code never imports tests. Third, a small Oxlint plugin in `scripts/src/lint/` that holds Topset's own rules, each with a test, for decisions that no generic rule can see.

## Problem

A rule that is not checked is a suggestion, and agents follow suggestions unevenly. Static analysis at scale works when checks run at the moment code is written, report few false positives, and say how to fix what they find [[1]](#sources) [[2]](#sources). Architecture rules that are written down but not run decay as the code grows; running them on every change is what keeps them true [[6]](#sources).

### Many ways to write the same thing

TypeScript allows several forms for most constructs: `T[]` and `Array<T>`, `type` and `interface`, `forEach` and `for…of`, nested ternaries and `if` chains, braces or none. Each agent picks whichever form it saw last, so diffs mix styles and reviewers spend attention on form instead of behaviour. The strict and stylistic type-checked configs exist to settle these choices once [[4]](#sources). Before this RFC the repository enabled 225 rules; none of the stylistic set was among them.

### Libraries used from any folder

The layer rules stop `http/` from importing `db/`, but nothing stopped a route from importing the database driver directly, or a service from importing the web framework. Either one ties a second folder to a library, so replacing or upgrading it touches more code, and the layer rule is bypassed in spirit while passing in letter.

### Decisions only the project knows

Some decisions are specific to Topset and no published rule covers them: loads are shown in pounds only; the training math must give the same answer as its Swift port for the same input, so it cannot read the clock; every service that reaches the database acts for one caller, so every query can be scoped to that caller's rows; and request and reply shapes belong to the contract package, where the OpenAPI and Swift generators see them. Today these live in prose and in review.

## Goals

1. Every generic rule that fits a TypeScript-only server and library codebase is enabled at error, by name, and `pnpm verify` passes with no disable comments.
2. Each API folder may import only the libraries it owns, and `packages/training/src/` imports only its own files. A wrong import fails lint with a message naming the folder that owns it.
3. Topset's own rules live in one plugin with a test per rule, and each message tells the agent what to write instead.
4. File names follow [RFC 0002](0002-architecture.md): `camelCase.ts`, enforced by lint rather than by review.

## Proposal

### 1. The rest of the generic rules

The config gains five named groups, each listed rule by rule as [RFC 0004](0004-lint.md) requires:

- **More bugs**: rules that catch code that misleads the reader or misbehaves at runtime, such as `array-callback-return`, `no-fallthrough`, `no-self-compare`, `no-implicit-coercion`, `typescript/no-unnecessary-condition`, `typescript/no-deprecated`, `typescript/require-await` and `typescript/strict-void-return`.
- **More type safety**: legacy and escape-hatch forms such as namespaces, `require`, the `Function` type and `{}` as a type.
- **More modules**: ES modules only, named exports only (`import/no-default-export`), one import per module, type imports at the top, `node:` for built-in modules.
- **More tests**: test files are named `*.test.ts` and use Vitest, never `node:test`.
- **One way**: the consistency rules, such as `curly`, `typescript/array-type`, `typescript/consistent-type-definitions` (interfaces), `unicorn/no-array-for-each`, `no-nested-ternary`, `unicorn/switch-case-braces`, `unicorn/catch-error-name` and `unicorn/filename-case` set to camelCase. Most of these fix themselves with `oxlint --fix`, so they cost an agent nothing [[4]](#sources) [[9]](#sources).

Some rules from the same sets are left out because they fight a decision already made: `unicorn/no-null` (the contract uses `null` for an absent value, and JSON has no `undefined`), `typescript/explicit-function-return-type` (inferred types are checked by the compiler, and route builders have types too long to write), `vitest/no-conditional-in-test` (the fixture runners branch on the fixture's kind), `import/no-namespace` (the contract imports each schema module as a namespace to build the registry), `no-bitwise` (the id encoder needs it) and `unicorn/no-process-exit` (command-line entry points exit with a status).

### 2. Import boundaries

Each API folder's existing `no-restricted-imports` override also names the libraries other folders own. The web framework is used from `http/`, the MCP SDK from `mcp/`, and the database driver and query builder from `services/` and `db/`. `packages/training/src/` may import only relative paths: no packages and no Node APIs, because the Swift port runs the same fixtures and must be able to match every line. Shipped code (`apps/api/src/`, `packages/*/src/`) may not import from `test/` or `fixtures/`.

### 3. Topset's own rules

Oxlint runs plugins written in JavaScript or TypeScript with the same rule interface as ESLint, and ships a `RuleTester` for testing them [[3]](#sources) [[5]](#sources). The plugin lives at `scripts/src/lint/plugin.ts`, one file per rule with its test beside it, and is loaded through `jsPlugins` in `oxlint.config.ts`:

- `topset/pounds-only`: no string in shipped code names kilograms.
- `topset/no-ambient-time`: package code does not read the clock or random numbers; it takes them as input.
- `topset/service-caller`: an exported service function that takes `Deps` takes a `Caller` next. The two functions that act for no user are named in the rule's options with the reason.
- `topset/contract-in-schema`: routes and tools do not define object schemas; they import them from `packages/schema`.
- `topset/no-catch-all-names`: no file or folder named `utils`, `helpers`, `common`, `misc` or `shared`.

A new project rule starts in this folder with a failing test, and its message says what to write instead.

### 4. File names

[RFC 0002](0002-architecture.md) names TypeScript files in camelCase, yet 30 of the 131 TypeScript files used kebab-case. `unicorn/filename-case` makes the rule hold for every file, and the generators write camelCase names, so the first file an agent creates already passes.

## Research

### Sources

1. [Sadowski et al. 2018, Lessons from Building Static Analysis Tools at Google](https://cacm.acm.org/research/lessons-from-building-static-analysis-tools-at-google/). Peer-reviewed (Communications of the ACM). Checks succeed when they run during development, report few false positives and suggest fixes.
2. [Sadowski et al. 2015, Tricorder: Building a Program Analysis Ecosystem](https://research.google/pubs/tricorder-building-a-program-analysis-ecosystem/). Peer-reviewed (ICSE). Project-specific analyzers are cheap to add once a platform runs them, and are judged by whether developers act on them.
3. [Oxc, JS Plugins](https://oxc.rs/docs/guide/usage/linter/js-plugins). Official docs. ESLint-compatible plugin interface for Oxlint, loaded with `jsPlugins`.
4. [typescript-eslint, Shared Configs](https://typescript-eslint.io/users/configs/). Official docs. The strict and stylistic type-checked rule sets, and why the stylistic set exists.
5. [ESLint, Custom Rules](https://eslint.org/docs/latest/extend/custom-rules). Official docs. Rule structure, `meta.schema` for options, and testing with `RuleTester`.
6. [Ford, Parsons, Kua and Sadalage 2022, Building Evolutionary Architectures, 2nd edition](https://www.oreilly.com/library/view/building-evolutionary-architectures/9781492097532/). Industry book. Architecture rules as fitness functions that run on every change.
7. [ArchUnit User Guide](https://www.archunit.org/userguide/html/000_Index.html). Official docs. Architecture rules as unit tests on the JVM; the model for an alternative below.
8. [dependency-cruiser](https://github.com/sverweij/dependency-cruiser). Official repository. Import rules for JavaScript and TypeScript checked from a separate config.
9. [Oxc, Rules](https://oxc.rs/docs/guide/usage/linter/rules.html). Official docs. The rule list, with which rules fix themselves.
10. [patternbook, oxlint.config.mts and lint/rules](https://github.com/Littletonconnor/patternbook). Open-source repository. A config in the same style with a local plugin of project rules and a test per rule.

### What we learned

1. A check earns its place by being acted on: low false positives, a message that names the fix, and a run at the moment of writing [[1]](#sources) [[2]](#sources). Hence errors only, run by `pnpm check` after each edit, and messages that say what to write.
2. Project rules are worth writing once the platform runs them cheaply [[2]](#sources). Oxlint's plugin interface and `RuleTester` make a project rule a short file and a test [[3]](#sources) [[5]](#sources), and a repository in the same style shows the pattern holding up across a dozen rules [[10]](#sources).
3. Consistency rules mostly fix themselves [[9]](#sources), so their cost falls on the first commit, not on every later agent.
4. Architecture rules hold only when run on every change [[6]](#sources). Import boundaries in the linter run after every edit; a separate tool would run later and more rarely [[8]](#sources).

## Alternatives considered

- **Do nothing.** Review catches style and placement eventually, at the cost of the reviewer's attention on every diff. Rejected because review is the scarcest resource when many agents write code.
- **A separate import checker** such as dependency-cruiser [[8]](#sources). It draws dependency graphs and checks cycles well, but adds a dependency, a second config and a second run, while Oxlint already reads every import on every edit.
- **Architecture tests** in the style of ArchUnit [[7]](#sources), written as Vitest tests over the source. They run only with the test suite, not after each edit, and their failures point at a test rather than at the line to change.
- **Enable whole categories** instead of naming rules. Fewer lines, but an Oxlint upgrade would change what is enforced without a decision, which [RFC 0004](0004-lint.md) rejects.

## Tradeoffs and risks

- The config lists about four hundred rules. That is the point of naming them, but adding a group means reading it, and some rules will turn out to fight the code; each such rule is removed with its reason rather than overridden per file.
- The plugin uses Oxlint's JavaScript plugin interface, which is newer than its native rules. If it breaks on an upgrade, the plugin tests fail first, in `scripts/`.
- A path-based rule can miss code moved to a new folder. Each rule's tests name the paths it covers, and new folders need an RFC, so a move is a visible decision.
- Revisit if a rule's findings are routinely fixed by working around the rule rather than by the change its message asks for.
