// The summary pnpm verify prints after running every step: one line per step,
// so a single run lists every failure.

export interface StepResult {
  readonly name: string;
  readonly passed: boolean;
}

export function summarize(
  results: readonly StepResult[],
  timing: { readonly seconds: number },
): { readonly passed: boolean; readonly text: string } {
  const failed = results.filter((result) => !result.passed);
  const lines = results.map((result) => `  ${result.passed ? "passed" : "FAILED"}  ${result.name}`);
  const head =
    failed.length === 0
      ? `verify: passed in ${timing.seconds} s`
      : `verify: ${failed.length} of ${results.length} steps failed in ${timing.seconds} s; fix each, then run it again`;
  return { passed: failed.length === 0, text: [head, ...lines].join("\n") };
}
