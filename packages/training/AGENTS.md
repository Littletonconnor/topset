# packages/training

Pure training math for Topset. Read README.md for what each formula does and why.

## Rules

- Pure functions only. No I/O, no clocks, no randomness, no dependencies. Inputs in, numbers out.
- Pounds only. RPE is 6, 7, 7.5 … 10. Never write "kg".
- Field names match packages/schema (the Zod contract). Inputs take only the fields the math reads.
- Every behaviour change starts as a case in `fixtures/*.json`, worked by hand. The Swift port runs the same files, so a fixture change is a contract change.
- Keep the speed budgets in `test/perf.test.ts` green. Do work once and cache by input (see `barbellLoads`, `muscleCredits`).
- `because` strings are the house voice: short, plain, at most 80 characters.
- Files under 200 lines, functions under 60.

## Commands

- `pnpm verify`: typecheck, lint, tests. Must pass with zero warnings.
- `pnpm vitest run test/<file>`: one test file.
- `pnpm mutate`: mutation testing, on demand, not in verify. Run it after changing the math; a
  surviving mutant is a case the fixtures miss. `--mutate src/<file>.ts` for one file.

## Where things live

- `src/` one file per measure; `src/progression/` for nextTarget.
- `fixtures/` shared JSON cases (e1rm, hard-sets, volume, loads, progression, readiness).
- `test/` fixture runner, invariant tests, perf budgets. Tests read `../catalog/exercises.json`.
