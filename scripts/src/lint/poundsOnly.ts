// Topset shows loads in pounds only, so no string in shipped code may name kilograms.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const KILOGRAMS = /\b(?:kgs?|kilos?|kilograms?)\b/i;
const UNIT_CODES = new Set(["lb", "kg"]);

/** Shipped code: the API and every package's src/. */
function isShipped(path: string): boolean {
  return !isTest(path) && (path.startsWith("apps/api/src/") || /^packages\/[^/]+\/src\//.test(path));
}

function message(word: string): string {
  return `"${word}" names kilograms, and Topset is pounds only. Write loads as \`185 lb × 5 @ RPE 8\`.`;
}

export const poundsOnly: Rule = {
  meta: { type: "problem", docs: { description: "No string in shipped code names kilograms." } },
  create(context) {
    if (!isShipped(repoPath(context.filename))) {
      return {};
    }
    const check = (node: { range: [number, number] }, text: string) => {
      // A unit code on its own is data, such as the lifter's unit setting.
      if (UNIT_CODES.has(text)) {
        return;
      }
      const found = KILOGRAMS.exec(text);
      if (found !== null) {
        context.report({ node, message: message(found[0]) });
      }
    };
    return {
      Literal(node) {
        if (typeof node.value === "string") {
          check(node, node.value);
        }
      },
      TemplateElement(node) {
        check(node, node.value.cooked ?? node.value.raw);
      },
    };
  },
};
