// Xcode knows every object in a project file by its ID. Two objects sharing
// one leave a project Xcode can't load: it then says the workspace has no
// "Topset" scheme and compiles nothing. Only a Mac opens the file, so this
// check finds the clash before a push.
import type { Problem } from "./problem.ts";

export const APP_PROJECT = "apps/ios/Topset.xcodeproj/project.pbxproj";

/** An object's opening line: its ID, its name when it has one, and a brace. */
const OBJECT = /^\t\t([0-9A-F]{24})(?: \/\* (.*?) \*\/)? = \{/gm;

export function checkProjectIds(project: string): Problem[] {
  const names = new Map<string, string[]>();
  for (const [, id = "", name = "unnamed"] of project.matchAll(OBJECT)) {
    names.set(id, [...(names.get(id) ?? []), name]);
  }
  return [...names]
    .filter(([, sharing]) => sharing.length > 1)
    .map(([id, sharing]) => ({
      file: APP_PROJECT,
      message: `${sharing.join(" and ")} share the ID ${id}, so Xcode can't open the project. Give the newer one an ID no other object has, here and where it is used.`,
    }));
}
