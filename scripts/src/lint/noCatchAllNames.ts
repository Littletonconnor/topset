// A file or folder name says what the code does, so the next reader knows where new code belongs.
import { repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const CATCH_ALL = new Set(["utils", "util", "helpers", "helper", "common", "misc", "shared", "stuff"]);

function catchAllSegment(path: string): string | undefined {
  return path
    .split("/")
    .map((segment) => segment.replace(/\..*$/, ""))
    .find((segment) => CATCH_ALL.has(segment));
}

export const noCatchAllNames: Rule = {
  meta: { type: "problem", docs: { description: "No catch-all file or folder names such as utils or helpers." } },
  create(context) {
    return {
      Program(node) {
        const segment = catchAllSegment(repoPath(context.filename));
        if (segment !== undefined) {
          context.report({
            node,
            message: `"${segment}" says nothing about what the code does. Name the file after what it exports and put it in the layer that uses it.`,
          });
        }
      },
    };
  },
};
