# RFC 0007: Prose

Status: Accepted (11 Dec 2026).

## Summary

Some rules are judgment calls that no type, lint rule, test or script can check: whether a failing test or the code is wrong, whether a new dependency earns its place, how a tool description should read to an AI client, when a screen should use a system component instead of a custom one. Agents learn these rules from prose, in instruction files such as `AGENTS.md` loaded into their context. Prose is the weakest way to state a rule. Nothing fails when an agent skips it, every line costs context on every task, and it goes stale unnoticed. Controlled studies found that instruction files did not generally raise agent success and raised cost by over 20%, although agents did follow the instructions in them [[1]](#sources), and adherence falls as instructions accumulate [[2]](#sources).

This RFC treats prose as the last resort and keeps it small, true and shrinking, with two choices specific to this repository. Instruction files are split by half of the repository as well as by folder, so an agent working on the API never loads the Swift rules. And because the Swift that agents learned in training is older than the Swift this repository uses, the most tempting prose in this repository, "use the modern API instead of the old one", is the first kind of prose to push down into lint.

## Problem

An instruction file is context, not configuration [[3]](#sources). The problem is not that prose is ignored; it is that prose is weak evidence of correctness, competes with the task for attention, and nothing reports when it becomes wrong.

### Prose that describes instead of instructs

Most instruction files describe architecture and implementation details [[4]](#sources). Repository overviews did not help agents in a controlled study [[1]](#sources). An agent lists folders and reads code itself, so description costs context without saving work [[5]](#sources).

### Rules that a check could enforce

A rule stated in prose and enforced by a check exists twice, and the prose copy drifts. If something must happen every time, it belongs in a check, not in an instruction file [[5]](#sources).

### Training data older than the codebase

Swift changes every year in ways that change idiomatic code: `@Observable` replaced `ObservableObject` for screen state in 2023 [[6]](#sources), Swift Testing arrived in 2024, the Swift 6 language mode made data races errors in 2024, and Swift 6.2 changed default concurrency behaviour in 2025 [[7]](#sources). A model's training data contains far more of the older idioms than the newer ones. Left alone, an agent writes the Swift it saw most. The natural fix is a paragraph in `AGENTS.md` listing the modern equivalents; that paragraph is a list of bans, and bans are what lint is for.

### One long file loaded on every task

Everything in an instruction file is loaded whether or not the task needs it, and adherence falls as instructions grow [[2]](#sources) [[3]](#sources). A root file that held both the SwiftUI rules and the MCP tool rules would load both on every task.

### Prose that goes stale

Only 13% to 20% of code changes update related comments [[8]](#sources). An instruction file that names a moved path or a removed command sends the agent looking for something that is not there.

## Goals

1. **Every prose rule is a judgment call, a command or a link.** Checked in review against the admission test in part 1.
2. **Instruction files are short.** Every `AGENTS.md` is at most 150 lines. Checked on every change.
3. **Instruction files are true.** Every path in a code span exists, every relative link resolves, and every `pnpm` script named exists. Checked on every change.
4. **Rules have one source.** Instructions live only in `AGENTS.md` files; `CLAUDE.md` only imports the `AGENTS.md` beside it. Checked on every change.
5. **Rules are written to be followed.** Each rule is a specific instruction with a reason, and no file uses shouted emphasis. Emphasis is checked on every change; the rest in review.
6. **Prose shrinks over time.** A rule that gets a check is removed from prose in the same change.

## Proposal

The parts are ordered by cost avoided: deciding what goes in prose first, then where it lives, how it is written, and how it stays true and shrinks.

### 1. The admission test

A rule goes in prose only when all three hold:

- **No check can express it.** If a type, lint rule, test, script or runtime check could catch the mistake, write that instead. The prose for an enforced rule is at most the command that runs the checks.
- **An agent would get it wrong without it.** If the answer is visible in the code and the agent would look, the rule is noise [[1]](#sources) [[5]](#sources).
- **It applies to most tasks in the file's scope.** A rule for one folder goes in that folder's file; a rule for one rare task goes in a linked document.

Applied to outdated Swift habits, the test sends almost everything to lint: `ObservableObject` and `@Published` outside named files, `DispatchQueue`, XCTest assertions outside UI tests, and `print` are all lint errors ([RFC 0004](0004-lint.md)), with messages that name the modern replacement. What stays in prose is what lint cannot see, such as preferring a system component to a custom one.

### 2. Where prose lives

`AGENTS.md` is the one format: plain Markdown read by most coding agents, where the nearest file in the tree takes precedence [[9]](#sources). Claude Code reads it through a `CLAUDE.md` whose only line is `@AGENTS.md` [[3]](#sources), which this repository already has.

- **The root file** (`AGENTS.md`) holds what every task needs: what Topset is, the command that defines done, judgment calls that apply to both halves, and links. It stays a map, not a manual [[10]](#sources).
- **One file per half.** `apps/ios/AGENTS.md` holds the app's judgment calls: follow Apple's Human Interface Guidelines and use system components first; long-press opens a sheet for edit and delete; the Instant rules that lint cannot check ([RFC 0008](0008-instant.md)). `apps/api/AGENTS.md` holds the server's: logic in a service, never a route or tool; tool descriptions are product copy; AI writes become proposals.
- **Package files** where a package has rules of its own: `packages/training/AGENTS.md` (fixture first, both languages in one change), `packages/schema/AGENTS.md` (contracts evolve additively), and `rfc/AGENTS.md` (how decisions are written).
- **Linked documents** for detail only some tasks need: the RFCs, and one short spec per feature with numbered acceptance criteria ([RFC 0005](0005-tests.md)), each linked from the folder file with one line on when to read it.

### 3. How each rule is written

- **A specific instruction with its reason.** "When a test fails, fix the code, because a test edited to pass hides the bug it found." The reason lets the model generalise to cases the rule did not name [[11]](#sources).
- **Say what to do.** Positive instructions work better than prohibitions [[11]](#sources); a prohibition that matters is usually a lint rule anyway.
- **No shouted emphasis.** Capitalised `IMPORTANT`, `MUST` or `NEVER` makes current models overapply a rule and does not fix the usual cause of a missed rule, which is a file too long [[5]](#sources) [[11]](#sources).

### 4. Keeping prose true

`pnpm check:agents` runs inside `verify` and fails, naming the file and the fix, when:

- an `AGENTS.md` passes 150 lines;
- a path in a code span does not exist, or a relative link does not resolve;
- a `pnpm` command named does not exist in the root or package `package.json`;
- an emphasis word appears in capitals outside a code span;
- another instruction format appears (`.cursorrules`, `.github/copilot-instructions.md`), or a `CLAUDE.md` does more than import its `AGENTS.md`.

These checks cover references, not meaning. Prose changes in the same change as the code it describes, and dead prose is deleted [[12]](#sources).

### 5. Pushing rules down

- **A mistake corrected twice gets a check**, at the lowest layer that can express it.
- **The prose goes when the check lands**, in the same change.
- **Every addition passes the admission test** in review. Instruction files grow through small additions [[4]](#sources); testing each one is what keeps them short.

## Research

### Sources

1. [Gloaguen et al. 2026, Evaluating AGENTS.md](https://arxiv.org/abs/2602.11988). Peer-reviewed (ICLR). Context files did not generally raise success and raised cost by over 20%; instructions were followed; overviews did not help.
2. [Jaroslawicz et al. 2025, How many instructions can LLMs follow at once?](https://arxiv.org/abs/2507.11538). Preprint. Accuracy fell as instructions rose to 500; the best model reached 68%; failures were mostly omissions.
3. [Claude Code: memory](https://code.claude.com/docs/en/memory). Official docs. Instruction files are context; keep each under 200 lines; `@AGENTS.md` imports.
4. [Chatlatanagulchai et al. 2025, Agent READMEs](https://arxiv.org/abs/2511.12884). Preprint. 2,303 context files: mostly commands, implementation details and architecture; they grow through small additions.
5. [Claude Code: best practices](https://code.claude.com/docs/en/best-practices). Official docs. Include only what the agent cannot find; rules that must always hold belong in hooks or checks.
6. [Apple, Migrating from ObservableObject to the Observable macro](https://developer.apple.com/documentation/swiftui/migrating-from-the-observable-object-protocol-to-the-observable-macro). Official docs. `@Observable` replaces `ObservableObject` and `@Published`, with finer-grained view updates.
7. [Swift.org 2025, Swift 6.2 Released](https://swift.org/blog/swift-6.2-released/). Official announcement. Approachable concurrency and default isolation change idiomatic Swift.
8. [Wen et al. 2019](https://www.inf.usi.ch/faculty/lanza/PUBS/P/Wen2019a.pdf). Peer-reviewed (ICPC). 13% to 20% of code changes update related comments.
9. [AGENTS.md](https://agents.md/). Specification. Plain Markdown; the nearest file takes precedence.
10. [Lopopolo 2026, Harness engineering (OpenAI)](https://openai.com/index/harness-engineering/). Industry report, self-reported. A root file of about 100 lines as a map; one large file failed.
11. [Claude prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices). Official docs. Reasons help generalisation; positive instructions; emphasis causes overtriggering.
12. [Google documentation best practices](https://google.github.io/styleguide/docguide/best_practices.html). Industry guidance. Update docs with code; delete dead docs.

### What we learned

1. Instruction files are followed but do not reliably raise success, and they cost context [1] [2] [3].
2. Description and enforced rules do not belong in prose [1] [4] [5].
3. Short files, reasons and positive phrasing are followed best [3] [10] [11].
4. Prose drifts unless checked and changed with its code [8] [12].
5. No source measures how training-data age affects agents writing Swift. The claim that agents default to older Swift idioms is an inference from how much older Swift exists in public code, and this RFC answers it with lint rather than prose so that the claim, if wrong, costs nothing.

## Alternatives considered

- **A "modern Swift" section in `apps/ios/AGENTS.md`.** Easy to write and read. Not chosen as the primary fix because each item is a ban a lint rule can enforce with a better message; the section would duplicate the rules and go stale.
- **One root file for both halves.** One place to read. Not chosen because every task would load the other half's rules.
- **Third-party Swift skill packs for agents.** Ready-made guidance on current SwiftUI and concurrency. Not chosen as a dependency because their rules target general apps and change outside this repository's review; individual ideas from them can become lint rules here.

## Tradeoffs and risks

- **Some judgment stays unchecked.** The admission test leaves real rules in prose, and they will sometimes be missed. A miss repeated twice becomes a check.
- **The 150-line limit forces detail out of the root file.** That is the intent; detail moves to folder files and specs, which load only when relevant.

Revisit if studies show a different file shape raises agent success, or if a folder file starts collecting rules that a check could enforce.
