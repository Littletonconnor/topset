// A small TopsetKit for the tests of the Swift checks: files by their path in
// the package, and what a check says about them.
import type { Problem } from "./problem.ts";
import { readSources } from "./swiftSource.ts";
import type { Sources } from "./swiftSource.ts";

const KIT = "apps/ios/Packages/TopsetKit/";

export function problemsIn(check: (sources: Sources) => Problem[], files: Readonly<Record<string, string>>): string[] {
  const sources = readSources(
    Object.keys(files).map((path) => KIT + path),
    (path) => files[path.slice(KIT.length)] ?? "",
  );
  return check(sources).map(({ file, message }) => `${file.slice(KIT.length)}: ${message}`);
}
