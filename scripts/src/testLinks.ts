// Tests stand on their own: a test's comments say what it proves, and never
// send the reader to an RFC. RFCs are standalone records of a decision; the
// code they produced does not point back at them.
import type { Problem } from "./problem.ts";

const RFC_IN_COMMENT = /^\s*(\/\/|\*|\/\*).*\bRFC \d{4}/;

function isTestFile(file: string): boolean {
  return file.endsWith(".test.ts") || /(^|\/)test\/[^/]+\.tsx?$/.test(file) || /Tests\/.+\.swift$/.test(file);
}

export function checkTestRfcLinks(files: readonly string[], read: (file: string) => string): Problem[] {
  return files.filter(isTestFile).flatMap((file) =>
    read(file)
      .split("\n")
      .flatMap((line, index) =>
        RFC_IN_COMMENT.test(line)
          ? [
              {
                file: `${file}:${index + 1}`,
                message: "Tests stand alone. Say what this proves without naming an RFC.",
              },
            ]
          : [],
      ),
  );
}
