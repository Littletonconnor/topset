# RFC 0018: Verified pushes

Status: Proposed.

## Summary

`pnpm verify` is the definition of done ([RFC 0001](0001-agent-first-repo.md)), and CI runs it again on every pull request. CI is meant to confirm a result, not to be the first place a failure shows up: a failure found there costs a round trip of minutes, blocks every other change that merges on top of it, and, because pull requests here merge without waiting for CI, can reach `main` before anyone reads it. Today nothing ties a push to a passing run. An edit made after `verify`, such as a repository-wide format, or a run that stopped at its first failure, both push code that `verify` never passed.

This RFC makes the rule mechanical. When `pnpm verify` passes, it records the exact content it checked. A git `pre-push` hook, which `pnpm install` turns on in every clone, refuses a push unless the commit being pushed has that exact content. `verify` also stops stopping early: it runs every step and every package after a failure and lists every problem at the end, so one run shows all the work left.

## Problem

Integration problems cost more the later they are found, because a later failure is triaged by someone without the change in mind and affects everyone who builds on it [[1]](#sources). Build failures also cluster: in a study of 14 Java projects on public CI, more than half of failed builds in 10 of the projects followed another failed build, and the fail ratio of the previous ten builds predicted the next outcome in every project [[2]](#sources). A red `main` tends to stay red. Three practices let failures reach CI first in this repository.

### Editing after verify

`verify` checks the working tree at the moment it runs. Any edit afterwards, by hand, by a formatter or by an agent tidying up, produces a commit that no run has seen. A repository-wide `oxfmt` after a passing run once reformatted two API files past the line limit, and the commit reached `main` with lint failing. What changes: a passing run records the content it checked, and only that content can be pushed.

### Runs that stop at the first failure

The root `verify` chains its steps with `&&`, and Turborepo's default on a failed task is to cancel every other task [[3]](#sources). A run that fails in one package says nothing about the rest, so the next run finds the next failure, and a run that was interrupted looks like a run that found one problem. What changes: every step and every package runs, and the summary at the end names each failure.

### A rule that lives only in prose

The rule that `verify` passes before a push is already written down, in the repository instructions and in the project's working notes. Prose is read selectively and forgotten under pressure; survey respondents report testing about three times more often than they actually do [[4]](#sources), and a rule that must always hold belongs in a check rather than in instructions [[5]](#sources). What changes: git enforces the rule for every person and every tool that pushes, with a message that says what to run.

## Goals

1. A push from any clone is refused unless `pnpm verify` passed on the exact content of every branch tip being pushed. Checked by the hook's tests, which push to a scratch remote with and without a passing record.
2. `pnpm install` turns the hook on, with no other setup, on a Mac and in a cloud container. Checked by `pnpm check:repo`, which fails when the hook folder or the install step is missing.
3. One `pnpm verify` run reports every failing step and package. Checked by the runner's tests, which make two steps fail and expect both in the summary.
4. CI's `verify` job fails less often than its pull requests are opened. Checked by comparing failed CI `verify` runs per week before and after.

## Proposal

The parts are ordered by how much of the problem each removes. The record and the hook close the gap completely for anyone who does not bypass git; the full run makes the hook cheap to satisfy; the instructions cover the bypass.

### 1. A passing run records what it checked

When every step passes, `pnpm verify` writes the git tree id of the working tree to a file inside the clone's git directory, which git never commits or pushes. A tree id is the hash git gives a snapshot of file contents [[6]](#sources), so two commits with the same files have the same tree id whatever their message, author or time. The runner computes it from a temporary index that includes untracked files that are not ignored, so a stray file `verify` saw but the commit lacks counts as a difference.

The runner computes the id before the first step and again after the last. `verify` itself rewrites `scripts/ratchets.json` when a lint-override or test count improves, and that file's new content comes from checks that just passed, so a change to it alone is recorded with the rest. Any other difference means something edited the files during the run, such as a formatter or a second agent; the runner then records nothing, names the files, and asks for another run. Turborepo replays packages whose inputs did not change, so that run takes seconds.

Recording a tree, not a commit, lets `verify` run before or after `git commit` and survives an amended message. Recording only after a full pass means a run that failed or was interrupted leaves the previous record, which no longer matches any new content.

### 2. A pre-push hook compares the push with the record

Git runs a `pre-push` hook before it sends anything, passing one line per ref with the local commit to be pushed, and aborts the whole push if the hook exits non-zero [[7]](#sources). The hook is a short shell script that calls a TypeScript check in `scripts/`. For each branch being pushed, it compares the tree of the commit with the recorded tree. Deleting a branch and pushing a tag are allowed, because neither adds content CI would verify.

When they differ, the push is refused with one message: the branch, and the instruction to run `pnpm verify` and push again. Only the tip of each branch is checked, because the tip is what CI and the merge see.

The hook lives in `scripts/hooks/`, tracked like any other file. Git looks for hooks in `.git/hooks` unless `core.hooksPath` names another folder [[7]](#sources), and a clone does not carry local configuration, so the root `package.json` gains a `prepare` script, which pnpm runs after every install of the root project [[8]](#sources). It sets `core.hooksPath` to `scripts/hooks` when the folder is a git checkout and does nothing otherwise, so the Railway build and other installs without a `.git` folder are unaffected.

This is a git hook, not an agent hook. Agent hooks run inside one coding tool's session and do not apply to a person at a terminal or to another tool. A git hook runs for every push from the clone, whoever makes it.

### 3. Verify runs every step and reports every failure

The root `verify` script becomes a small runner in `scripts/` that runs the same steps in the same order: the format check, `check:repo`, every package's `verify` through Turborepo with `--continue=always`, which keeps running tasks after a failure and exits with the highest exit code it saw [[3]](#sources), and the test-count check. A failing step does not stop the next. At the end the runner prints one line per step, passed or failed, and exits non-zero if any failed. Steps that read another step's output, such as the test-count check reading test results, report a missing input as a failure of their own.

### 4. The instructions name the rule and the bypass

Git skips the hook when `git push` is given `--no-verify`. The root `AGENTS.md` states that a push needs a passing `pnpm verify` on that content, that the hook enforces it, and that `--no-verify` is not used. CI's `verify` job stays as it is and remains the check of record for a merge.

## Research

### Sources

1. [Winters, Manshreck and Wright 2020, Software Engineering at Google, chapter 23: Continuous Integration](https://abseil.io/resources/swe-book/html/ch23.html). Engineering report. The cost of a bug grows the later it is caught; presubmit runs fast, reliable checks; new work on top of known failures is discouraged.
2. [Rausch et al. 2017, An Empirical Analysis of Build Failures in the Continuous Integration Workflows of Java-Based Open-Source Software](https://flosshub.org/content/empirical-analysis-build-failures-continuous-integration-workflows-java-based-open-source-so). Peer-reviewed (MSR 2017). 14 projects on Travis CI; failures follow failures; recent build stability is the strongest predictor. Read as abstract only.
3. [Turborepo, `turbo run` reference, `--continue`](https://turborepo.dev/docs/reference/run). Official docs. The default `never` cancels all tasks on an error; `always` runs every task and exits with the highest exit code.
4. [Hilton et al. 2016, Usage, Costs, and Benefits of Continuous Integration in Open-Source Projects](https://cs.uwaterloo.ca/~m2nagapp/courses/CS846/1171/papers/hilton_ase16.pdf). Peer-reviewed (ASE 2016). 34,544 projects and a survey; 79.61% of respondents say CI catches bugs earlier. The "three times" figure is the paper citing earlier work on self-reported testing, so it is secondary here.
5. [Claude Code: best practices](https://code.claude.com/docs/en/best-practices). Official docs. Rules that must always hold belong in deterministic checks, not in instructions.
6. [Git, Git Internals: Git Objects](https://git-scm.com/book/en/v2/Git-Internals-Git-Objects). Official docs. A tree object records a snapshot's file names and contents, addressed by its hash.
7. [Git, githooks: pre-push and core.hooksPath](https://git-scm.com/docs/githooks). Official docs. The hook's input format, that a non-zero exit aborts the push, and that `core.hooksPath` moves the hooks folder.
8. [pnpm, Scripts: lifecycle scripts](https://pnpm.io/scripts). Official docs. `pnpm install` runs the root project's `prepare` script.
9. [Husky](https://typicode.github.io/husky/). Official docs. A hook manager that works by setting `core.hooksPath` from a `prepare` script.

### What we learned

1. Failures found late cost more and spread to other work, and a failing build makes the next failure more likely [[1]](#sources) [[2]](#sources). Catching them before the push is the cheapest point after the editor.
2. The widely used way to share hooks through a repository is the same as this proposal's: a tracked folder, `core.hooksPath`, and a `prepare` script [[7]](#sources) [[8]](#sources) [[9]](#sources). The mechanism is a git setting, not a dependency.
3. Running all tasks after a failure is a documented Turborepo mode, and its exit code still reports the failure [[3]](#sources).
4. Sources agree that presubmit checks should be fast and reliable [[1]](#sources). This RFC goes further than its sources by running the full `verify`, not a fast subset, before each push; Turborepo's cache keeps a repeat run short, and the alternative is the failure this RFC exists to prevent.

## Alternatives considered

**Keep the rule in prose.** Free, and it already exists. It held until an edit after a passing run reached `main`; prose is followed most of the time, and the failure it lets through is the expensive one [[4]](#sources) [[5]](#sources).

**Run `verify` inside the hook.** Simpler to explain, and nothing needs recording. A push would then take as long as a full run, including the Swift steps, every time, even straight after a passing run, and a push made while the tree has unrelated edits would verify the wrong content. Recording the tree checks the right content and makes a push instant.

**A pre-commit hook.** Catches problems one step earlier. Commits are cheap and frequent, often made mid-work on purpose, and a full `verify` per commit is too slow to tolerate; only what leaves the clone needs to be proven.

**Husky or Lefthook.** Both manage hooks well and Husky is about 2 kB [[9]](#sources). This repository needs one hook, and a dependency must earn its place; a `prepare` script setting one git option does the same work with none.

**Make CI required before merge.** CI stays the check of record. Waiting for it on every pull request is slower than proving the result before the push, and it still finds failures after they leave the clone.

## Tradeoffs and risks

- **Bypass.** `git push --no-verify`, a clone installed with scripts disabled, or a push from a tool that ignores hooks skips the check. CI still runs `verify`, and the instructions forbid the flag. If bypassed pushes keep breaking CI, revisit with a server-side check.
- **Machine differences.** A run on Linux skips the Mac-only iOS steps, so a pushed Swift change is proven only for the Linux targets, as today. The record says that `verify` passed where it ran, not that macOS CI will.
- **Edits during a run.** A file changed by anything other than `verify` while it runs means another run. Turborepo's cache keeps that run short.
- **Stale records.** The record is one tree id per clone. Switching branches and back keeps it valid only while the content is identical, which is correct.
