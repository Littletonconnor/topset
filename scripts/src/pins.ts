// Every tool has one version everywhere (RFC 0009, part 6; RFC 0010, part 11).
// A dependency in any package.json names an exact version, so a fresh install
// on a Mac, on Linux and in CI resolves the same code. Workspace packages are
// linked with workspace:*.
import type { Problem } from "./problem.ts";
import { isRecord } from "./ratchets.ts";

const SECTIONS = ["dependencies", "devDependencies", "optionalDependencies", "peerDependencies"];
const EXACT = /^(\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?|workspace:\*)$/;

export function checkPins(files: readonly string[], read: (file: string) => string): Problem[] {
  return files
    .filter((file) => file === "package.json" || file.endsWith("/package.json"))
    .flatMap((file) => {
      const manifest: unknown = JSON.parse(read(file));
      if (!isRecord(manifest)) {
        return [];
      }
      return SECTIONS.flatMap((section) => {
        const deps = manifest[section];
        if (!isRecord(deps)) {
          return [];
        }
        return Object.entries(deps)
          .filter(([, version]) => typeof version !== "string" || !EXACT.test(version))
          .map(([name, version]) => ({
            file,
            message: `${name} is "${String(version)}". Pin an exact version, such as "1.2.3", or workspace:* for a package here. (RFC 0009)`,
          }));
      });
    });
}
