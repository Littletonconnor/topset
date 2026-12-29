// No check is switched off from inside the code (RFC 0004, part 1). An
// exception is a named override in oxlint.config.ts, .swiftlint.yml or the
// site's Stylelint config, where
// it is visible in one place. The words are assembled at runtime so this file
// does not match itself.
import type { Problem } from "./problem.ts";

const DIRECTIVES = [
  ["oxlint", "-disable"],
  ["eslint", "-disable"],
  ["swiftlint", ":disable"],
  ["stylelint", "-disable"],
  ["@ts", "-ignore"],
  ["@ts", "-expect-error"],
  ["@ts", "-nocheck"],
].map(([head = "", tail = ""]) => head + tail);

const SOURCE = /\.(tsx?|css|swift)$/;

export function checkDisableComments(files: readonly string[], read: (file: string) => string): Problem[] {
  return files
    .filter((file) => SOURCE.test(file))
    .flatMap((file) => {
      const text = read(file);
      return DIRECTIVES.filter((directive) => text.includes(directive)).map((directive) => ({
        file,
        message: `Remove "${directive}". Fix the code, or add a named override with its reason to the lint config. (RFC 0004)`,
      }));
    });
}
