// Loads read in the lifter's unit (RFC 0022), so no string in shipped code
// writes a weight unit after a number or a value ("185 lb", `${load} kg`), or
// names one in a sentence ("Loads are in pounds."). The formatters read the
// unit from the lifter's setting instead. Prose that teaches an AI the
// notation, and the contract that says every _lb field is pounds, are the
// exceptions.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const AFTER_NUMBER = /\d\s*(?:lbs?|kgs?)\b/i;
const AFTER_VALUE = /^\s*(?:lbs?|kgs?)\b/i;
/** A unit word anywhere; only checked in prose, a string with a space in it. */
const UNIT_WORD = /\b(?:lbs?|kgs?|pounds?|kilograms?)\b/i;

/** Files whose words teach the notation to a model, with examples in both units. */
const TEACHING = new Set([
  "apps/api/src/mcp/glossary.ts",
  "apps/api/src/mcp/homeCheck.ts",
  "apps/api/src/mcp/instructions.ts",
  "apps/api/src/services/voiceLint.ts",
]);

/** Shipped code: the API and every package's src/. */
function isShipped(path: string): boolean {
  return !isTest(path) && (path.startsWith("apps/api/src/") || /^packages\/[^/]+\/src\//.test(path));
}

/** The contract's descriptions say which fields are pounds, which is the same for every lifter. */
function isContract(path: string): boolean {
  return path.startsWith("packages/schema/src/");
}

function afterLoad(found: string): string {
  return `"${found.trim()}" hard-codes a weight unit. Format loads with formatLb or loadText, which read the lifter's unit.`;
}

function inProse(found: string): string {
  return `"${found}" names a weight unit in a sentence. Say "load" or "weight", or read the unit from the lifter's setting with displayUnit.`;
}

export const weightUnitFromSetting: Rule = {
  meta: {
    type: "problem",
    docs: { description: "No string in shipped code writes a weight unit after a load or names one in prose." },
  },
  create(context) {
    const path = repoPath(context.filename);
    if (!isShipped(path) || TEACHING.has(path)) {
      return {};
    }
    const prose = !isContract(path);
    /** Reports the first finding in `text`: a unit after a load, else a unit word in prose. */
    const check = (node: { range: [number, number] }, text: string, after: RegExp | undefined) => {
      const load = after?.exec(text) ?? AFTER_NUMBER.exec(text);
      if (load !== null) {
        context.report({ node, message: afterLoad(load[0]) });
        return;
      }
      const word = prose && /\S\s+\S/.test(text) ? UNIT_WORD.exec(text) : null;
      if (word !== null) {
        context.report({ node, message: inProse(word[0]) });
      }
    };
    return {
      Literal(node) {
        if (typeof node.value === "string") {
          check(node, node.value, undefined);
        }
      },
      TemplateLiteral(node) {
        for (const [index, quasi] of node.quasis.entries()) {
          check(quasi, quasi.value.cooked ?? quasi.value.raw, index > 0 ? AFTER_VALUE : undefined);
        }
      },
    };
  },
};
