# RFC 0001: Agent-first repository

Status: Accepted (11 Dec 2026).

## Summary

Topset is built mostly by coding agents and reviewed by one maintainer who reads TypeScript but not Swift. An agent-first repository is one where the cheapest way for an agent to make a change is also the correct way, and where a wrong change fails before anyone reviews it. In this repository that matters more than usual: on the Swift side, a reviewer cannot catch a mistake by reading the diff, so whatever the checks do not catch reaches the phone.

This RFC orders the ways of making mistakes fail by how deterministic they are, the same order for both languages. Architecture comes first, then types, lint rules, tests, and runtime verification. Prose instructions come last, for judgment calls only. Most of the effort goes into the bottom layers, because they fail the build, run earliest, and cannot be skipped. Every correction that has to be made twice is pushed down to the lowest layer that can catch it. RFCs 0002 to 0007 design each layer for Swift and TypeScript; 0008 and 0009 add the two rules specific to this product and this repository.

## Problem

Coding agents act on three inputs: the files they open, the nearest existing example, and the feedback their tools return. A convention that is not part of one of those inputs is not reliably followed.

Instructions in context files are model context, not constraints. Compliance is not guaranteed, and adherence drops as files grow [[10]](#sources). In a controlled study across several agents, context files did not generally raise task success while raising inference cost by over 20% [[6]](#sources). Static analysis results shown outside the normal workflow go unused, and warnings get ignored [[4]](#sources). Agents also replicate whatever patterns already exist, including poor ones, so every unenforced convention drifts further with each change [[8]](#sources).

Three facts about this repository raise the stakes.

### Review cannot catch Swift mistakes

Code review is the usual last line of defence. Here, roughly half the code will be Swift, a language the reviewer does not read. A force unwrap that crashes on an empty workout, a write on the wrong thread, or a screen that blocks on the network all look plausible to someone who does not know the language. For the Swift half of the repository, the checks are the review.

### Models write Swift less reliably than TypeScript

Benchmarks of code generation consistently score JavaScript and TypeScript among the strongest languages [[12]](#sources). A Swift-specific benchmark of 44 code models found that scores dropped on problems that need Swift's own features, and that only 5 of the 44 stayed within two points of their Python score [[11]](#sources). The benchmark is small and the gap varies by model, but its direction is consistent: an agent writing Swift needs more feedback, not less.

### Two toolchains, two machines

TypeScript builds and tests anywhere. The iPhone app ships only from a Mac with Xcode, and cloud agents run on Linux. A rule that is only checked on a Mac is not checked for a change a cloud agent makes, unless continuous integration (CI) runs it. The definition of done has to name one command that means the same thing wherever it runs, and say which of its steps a Mac must finish.

## Goals

1. **Mistakes fail before review.** Every convention is enforced by a check at the lowest layer of the pyramid that can express it, in both languages. Only judgment calls are left to prose.
2. **One command defines done.** A change is finished when `pnpm verify` passes with no errors and no warnings. On Linux it runs every TypeScript step and compiles and tests the whole app against stand-ins for Apple's frameworks; on a Mac or in macOS CI it also builds and tests the app. A change joins `main` only when both are green on the commit `main` will become.
3. **Feedback arrives during the edit.** Checks report on an edited file within seconds, so a mistake is fixed in the same step that made it.
4. **Checks cannot be switched off from the code.** There are no disable comments in either language, no TypeScript `@ts-` directives or assertions other than `as const`, and no Swift force operators or unchecked concurrency escapes. Every exception is a named override in one config file.
5. **Repeated mistakes stop repeating.** A mistake corrected twice gets a check that fails on it, so the prose layer shrinks over time.

## The priority pyramid

![Priority pyramid: architecture at the base, then types, lint rules, tests, runtime verification, and prose at the top. Each layer names its TypeScript and Swift tools.](assets/0001-pyramid.svg)

The layers are ordered by how deterministic they are. A lower layer fails earlier, cannot be ignored, and costs less per check. Issues caught at compile time are far more often judged real problems than issues reported later on checked-in code (74% against 21% in one large-scale study), and checks only change behaviour when they block [[4]](#sources). Feedback inside the edit loop measurably improves agent results [[1]](#sources) [[2]](#sources) [[3]](#sources), while prose instructions on their own do not [[6]](#sources) [[7]](#sources).

The rule that follows: solve a problem at the lowest layer that can express it. Move up only when the layer below cannot.

The two languages do not have the same strengths, and the pyramid uses that. Swift's compiler enforces module boundaries, exhaustive `switch` statements, unused values and data-race safety on its own, so on the Swift side more rules live in the bottom two layers and fewer need lint. TypeScript's types are erased at runtime and its module system lets any file import any other, so on that side lint carries more of the load.

### 1. Architecture

An agent sees only the files it opens and takes the shortest path that compiles, so the shortest path has to be the right one. Architecture gives every kind of module one home and fixes which code may import which. In Swift that is enforced by the compiler, because each layer is a separate module that can only import what its manifest lists. In TypeScript it is enforced by lint. Structure that is not checked erodes through small, reasonable-looking changes, and agents speed that up by repeating what they see [[5]](#sources) [[8]](#sources).

Design: [RFC 0002: Architecture](0002-architecture.md).

### 2. Types

The compiler is the earliest and most trusted check, but only while nothing can tell it to stop checking. TypeScript's `any`, `as` and `@ts-ignore`, and Swift's `!`, `try!`, `as!` and `@unchecked Sendable`, each silence the compiler without proving anything, and an agent under pressure to pass a build will use whichever escape is available. This layer turns every check on, closes those escapes, and parses every value from outside the program at the boundary where it enters.

Design: [RFC 0003: Types](0003-types.md).

### 3. Lint rules

Lint covers every convention the type system cannot express. A linter that rejects bad edits measurably improves agent results, and its error message acts as the instruction, so every message names the fix [[1]](#sources) [[2]](#sources). Rules are errors, never warnings, and each one lands with every existing violation fixed, because warnings are ignored and existing code gets copied [[4]](#sources).

Design: [RFC 0004: Lint](0004-lint.md).

### 4. Tests

Tests cover what types and lint cannot see: behaviour, data integrity and agreement between the two languages. Feedback from tests lets models repair most of the incorrect programs they produce [[3]](#sources). The training math exists in both languages, so the same fixture files run in both, and a disagreement fails the build.

Design: [RFC 0005: Tests](0005-tests.md).

### 5. Runtime verification

Static checks cannot show that a screen renders, that dark mode is legible, or that an MCP tool answers a real client. Agents have been observed declaring features finished without running them end to end, and giving them a way to drive the product fixed it [[9]](#sources). This layer opens every screen of the app and calls every tool of the API on every change, and keeps screenshots as evidence a reviewer who does not read Swift can check.

Design: [RFC 0006: Runtime verification](0006-runtime-verification.md).

### 6. Prose

Some rules are judgment calls no tool can check, and those go in short `AGENTS.md` files next to the code they govern. Overviews of the repository do not improve results and add cost [[6]](#sources) [[7]](#sources). Nothing fails when an agent skips a prose rule, so a rule lives here only when no lower layer can express it.

Design: [RFC 0007: Prose](0007-prose.md).

### Cross-cutting rules

Three product rules bound every change, whichever layer enforces them.

**Topset works without AI.** Topset's value to a lifter does not depend on connecting an AI. Every screen, state and feature is complete for a lifter who never connects one: progression falls back to rule-based double progression, the server computes every number, and Home, History and Programs show their full content without AI input. A connected AI reads the record, proposes changes the lifter accepts, and writes notes, reports and insights; each of these is added to a screen that already stands on its own, and an AI section with nothing to show takes no space. The no-AI state of each screen is designed and tested first, and the AI state is tested as an addition to it.

**Topset has no AI costs of its own.** Topset never runs, hosts or calls a language model. The judgment comes from the AI the lifter already uses, which reaches Topset over MCP and is paid for by the lifter's own subscription. This keeps the cost of serving a lifter independent of how much AI they use, and keeps their data in tools they chose. `pnpm check:repo` enforces it: no package may depend on a model provider's SDK, and no source file may call a model provider's API or import Apple's on-device model framework.

Two further decisions cut across every layer and get their own RFCs. [RFC 0008: Instant](0008-instant.md) makes "every tap feels immediate" a property of the structure and a set of budgets that fail the build. [RFC 0009: Monorepo and codegen](0009-monorepo-and-codegen.md) keeps the two languages in one repository and generates every type that would otherwise be copied by hand from one to the other.

### Verified pushes

`pnpm verify` only defines done if nothing can skip it. A failure first seen in CI costs a round trip of minutes and blocks every change that builds on it, and a failing build makes the next failure more likely [[13]](#sources) [[14]](#sources). Two habits let failures through: editing after a passing run, where even a format can push a file past a lint limit, and a run that stops at its first failure and hides the rest. Git and the runner close both.

- **A passing run records what it checked.** `pnpm verify` writes the git tree id of the working tree, a hash of every file's content, into the clone's git directory. A file that changed during the run means nothing is recorded, except `scripts/ratchets.json`, which `verify` itself updates.
- **A `pre-push` hook compares.** It refuses a branch whose tip does not have the recorded tree, and says to run `pnpm verify`. `pnpm install` turns it on in every clone by pointing git's `core.hooksPath` at `scripts/hooks` [[15]](#sources). It is a git hook, not an agent hook, so it holds for every person and tool that pushes.
- **Every step runs.** `verify` carries on after a failure, in the root steps and across packages (Turborepo's `--continue=always` [[16]](#sources)), and ends with one line per step, so one run shows all the work left.

`git push --no-verify` skips the hook and is not used. CI runs `verify` again as the check of record. A run on Linux compiles all the Swift but not against Apple's own frameworks, so macOS CI still proves how the app looks and behaves.

### A main that never fails

A verified push proves one branch on Linux. It does not prove what `main` becomes. In the last week of December 2026, 67 of the 99 iPhone builds of `main` that finished had failed. 30 never got a Mac before GitHub gave up waiting, 18 did not compile on one, 15 drew a component differently from its reviewed picture, and 4 failed another test. A handful of mistakes made most of those: each was merged before its Mac build ran, and every later merge then failed with it. A red `main` also hides the next mistake, because a build that already fails cannot say what else broke.

So `main` is not checked after it changes; it changes only to a commit that was checked. This is the lowest layer that can express the rule: no agent has to remember it, and GitHub refuses everything else.

- **One way in.** `main`'s ruleset requires the `main-gate` status, which only `land.yml` gives, and nobody may bypass it. A merge button, an API call and a direct push are all refused.
- **The commit that is tested is the one that lands.** A pull request asks with the `land` label. The ready ones are merged on the `landing` branch, that commit runs every Linux check and the Mac build, and `main` moves to that same commit. Two changes that pass apart and fail together are caught, because they were tested together.
- **A group shares a Mac.** Up to eight land in one run. When a group fails, half of it is tried, then half again, until one change is alone. If it fails twice, it is sent back with a comment, and the rest land. A failure that does not repeat is nobody's fault.
- **No answer is not a failure.** When GitHub has no Mac free, the group is tried again and nobody is sent back. After ten tries in a row it says so on the pull requests and waits.
- **Release follows.** `server`, the branch Railway deploys, moves in the same push, and TestFlight takes only commits that passed.

The price is time: a change joins `main` when its group has passed, not when its author is done. GitHub's own merge queue does the same job but is offered only to repositories an organization owns [[17]](#sources). If `land.yml` itself breaks, the maintainer switches the ruleset off to merge the repair; the checks then run on `main` after the push, as they used to.

## Research

### Sources

1. [Yang et al. 2024, SWE-agent](https://arxiv.org/abs/2405.15793). Peer-reviewed (NeurIPS). A linter that rejects invalid edits raised SWE-bench Lite resolution from 15.0% to 18.0%.
2. [Blyth et al. 2025](https://arxiv.org/abs/2508.14419). Preprint. Iterative static analysis feedback cut security issues from over 40% to 13% and readability issues from over 80% to 11%.
3. [Dolcetti et al. 2024](https://arxiv.org/abs/2412.14841). Preprint. Test and static analysis feedback let models repair 62% of incorrect programs and 89% of reported vulnerabilities.
4. [Sadowski et al. 2018, Lessons from building static analysis tools at Google](https://research.google/pubs/lessons-from-building-static-analysis-tools-at-google/). Peer-reviewed (CACM), industry. Build-time checks need no effective false positives; warnings are ignored; 74% of compile-time issues judged real against 21% in checked-in code.
5. [Li et al. 2021, Understanding architecture erosion](https://arxiv.org/abs/2103.11392). Preprint, practitioner study. Erosion is mostly detected through symptoms, with few dedicated tools.
6. [Gloaguen et al. 2026](https://arxiv.org/abs/2602.11988). Peer-reviewed (ICLR). Context files did not generally raise success and added over 20% cost.
7. [Khatri 2026](https://arxiv.org/html/2607.27250v1). Preprint, small sample. No measurable change in correctness across context strategies over 288 runs.
8. [Lopopolo 2026, Harness engineering (OpenAI)](https://openai.com/index/harness-engineering/). Industry report, self-reported. Layered architecture enforced by custom linters and structural tests; agents replicate existing patterns.
9. [Young 2025, Effective harnesses for long-running agents (Anthropic)](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents). Industry report. Agents marked features done without end-to-end testing; giving them browser automation fixed it.
10. [Claude Code memory](https://code.claude.com/docs/en/memory). Official docs. Context files are not enforced; keep each under 200 lines.
11. [MacPaw Research 2025, SwiftEval](https://arxiv.org/abs/2505.24324). Peer-reviewed workshop paper (FORGE at ICSE). 28 hand-written Swift problems across 44 code models; scores drop on Swift-specific features, and only 5 of 44 stay within two points of Python.
12. [Cassano et al. 2022, MultiPL-E](https://arxiv.org/abs/2208.08227). Peer-reviewed (TSE). JavaScript and TypeScript scores are consistently high and sometimes exceed Python.
13. [Winters, Manshreck and Wright 2020, Software Engineering at Google, chapter 23: Continuous Integration](https://abseil.io/resources/swe-book/html/ch23.html). Engineering report. The cost of a bug grows the later it is caught.
14. [Rausch et al. 2017, An Empirical Analysis of Build Failures in the Continuous Integration Workflows of Java-Based Open-Source Software](https://flosshub.org/content/empirical-analysis-build-failures-continuous-integration-workflows-java-based-open-source-so). Peer-reviewed (MSR). 14 projects; failures follow failures. Read as abstract only.
15. [Git, githooks: pre-push and core.hooksPath](https://git-scm.com/docs/githooks). Official docs. A non-zero exit aborts the push; `core.hooksPath` moves the hooks folder.
16. [Turborepo, `turbo run` reference, `--continue`](https://turborepo.dev/docs/reference/run). Official docs. `always` runs every task and exits with the highest exit code.
17. [GitHub, Managing a merge queue](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue). Official docs. How the queue tests grouped changes, and which repositories may use it.

Source 11 was read through its abstract and project page; its benchmark is small and its comparison is to Python, not TypeScript, so it is used for direction only. Industry throughput figures in source 8 are self-reported and are not used.

### What we learned

1. Feedback in the edit loop improves agent output; instructions alone do not measurably help [1] [2] [3] [6] [7].
2. A check only works if it is actionable, early, and blocking, with near-zero false positives [4].
3. Existing code is part of the prompt, so a rule lands together with the cleanup of every violation [4] [8].
4. Architecture has to be checked mechanically to survive [5] [8].
5. Static checks are not verification of rendered behaviour [9].
6. Models are measurably weaker in Swift than in TypeScript [11] [12]. This RFC goes further than the sources in concluding that the Swift side needs stricter checks than the TypeScript side, not the same ones, because its reviewer cannot make up the difference.

## Alternatives considered

- **Run `verify` inside the push hook, or before each commit.** Nothing to record. Not chosen because every push or commit would take as long as a full run, and a tree with unrelated edits would verify the wrong content.
- **Require each pull request's own checks and let it merge.** A setting and no code. Not chosen because it tests each change against an older `main`, so two that don't fit still break it, and requiring an up-to-date branch would rebuild every open pull request on a Mac after each merge.
- **Merge at once and revert what fails.** Nothing waits. Not chosen because `main` still fails for up to an hour, and work started from it inherits the failure.
- **Prose-only conventions in a long `AGENTS.md`.** Cheapest to write. Rejected because nothing fails when an agent ignores it, and controlled studies found no success gain at higher cost.
- **One rule set per language, each designed on its own.** Each side would follow its community's defaults. Rejected because a maintainer working across both would learn two philosophies, and agents moving between the two halves would carry habits across. The layers are shared; the tools differ.
- **Rely on review for Swift and on checks only for TypeScript.** Matches how most teams split work by expertise. Rejected because the one reviewer cannot review Swift.

## Tradeoffs and risks

- **Strict rules add friction to small changes.** Mitigated by error messages that state the fix.
- **False positives erode trust in checks.** Mature programs disable checks above 10% effective false positives [4]. A rule that misfires gets a narrower selector or a named override in the same change.
- **The Mac is a bottleneck.** Some checks cannot run on Linux. `apps/ios/StandIns` declares the Apple APIs the app uses, so Linux compiles every target and runs most tests, and a cloud agent learns of most mistakes before pushing. Pictures, SwiftData on disk and the Xcode project still wait for macOS CI.
