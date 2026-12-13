// Loads read in the lifter's unit (RFC 0022), so no string in shipped code
// writes a weight unit after a number or a value: "185 lb", `${load} kg`. The
// formatters read the unit from the lifter's setting instead. Prose that
// teaches an AI the notation is the exception, listed by file.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const AFTER_NUMBER = /\d\s*(?:lbs?|kgs?)\b/i;
const AFTER_VALUE = /^\s*(?:lbs?|kgs?)\b/i;

/** Files whose words teach the notation to a model, with examples in both units. */
const TEACHING = new Set(["apps/api/src/mcp/glossary.ts", "apps/api/src/mcp/instructions.ts"]);

/** Shipped code: the API and every package's src/. */
function isShipped(path: string): boolean {
  return !isTest(path) && (path.startsWith("apps/api/src/") || /^packages\/[^/]+\/src\//.test(path));
}

function message(found: string): string {
  return `"${found.trim()}" hard-codes a weight unit. Format loads with formatLb or loadText, which read the lifter's unit.`;
}

export const weightUnitFromSetting: Rule = {
  meta: { type: "problem", docs: { description: "No string in shipped code writes a weight unit after a load." } },
  create(context) {
    const path = repoPath(context.filename);
    if (!isShipped(path) || TEACHING.has(path)) {
      return {};
    }
    const check = (node: { range: [number, number] }, text: string, pattern: RegExp) => {
      const found = pattern.exec(text);
      if (found !== null) {
        context.report({ node, message: message(found[0]) });
      }
    };
    return {
      Literal(node) {
        if (typeof node.value === "string") {
          check(node, node.value, AFTER_NUMBER);
        }
      },
      TemplateLiteral(node) {
        for (const [index, quasi] of node.quasis.entries()) {
          const text = quasi.value.cooked ?? quasi.value.raw;
          check(quasi, text, AFTER_NUMBER);
          if (index > 0) {
            check(quasi, text, AFTER_VALUE);
          }
        }
      },
    };
  },
};
