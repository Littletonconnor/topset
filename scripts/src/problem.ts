// What every check returns: the file at fault and a message that says what to
// do instead, because the message is the instruction an agent reads.

export interface Problem {
  readonly file: string;
  readonly message: string;
}

/** Prints each problem as `file: message` and returns the exit code. */
export function report(title: string, problems: readonly Problem[]): number {
  if (problems.length === 0) {
    return 0;
  }
  process.stderr.write(`${title}: ${problems.length} problem${problems.length === 1 ? "" : "s"}\n`);
  for (const { file, message } of problems) {
    process.stderr.write(`  ${file}: ${message}\n`);
  }
  return 1;
}
