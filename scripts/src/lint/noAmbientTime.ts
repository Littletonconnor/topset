// Package code is a pure function of its input: no clock and no randomness it did not receive.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const AMBIENT = new Set(["Date.now", "Math.random", "performance.now", "crypto.randomUUID"]);

const MESSAGE =
  "Package code must give the same answer for the same input, here and in the Swift port that runs the same fixtures. Take the time or the random value as a parameter.";

function isPackageSource(path: string): boolean {
  return !isTest(path) && /^packages\/[^/]+\/src\//.test(path);
}

export const noAmbientTime: Rule = {
  meta: { type: "problem", docs: { description: "Package code takes the time and random values as input." } },
  create(context) {
    if (!isPackageSource(repoPath(context.filename))) {
      return {};
    }
    return {
      CallExpression(node) {
        const { callee } = node;
        if (
          callee.type === "MemberExpression" &&
          callee.object.type === "Identifier" &&
          callee.property.type === "Identifier" &&
          AMBIENT.has(`${callee.object.name}.${callee.property.name}`)
        ) {
          context.report({ node, message: MESSAGE });
        }
      },
      NewExpression(node) {
        if (node.callee.type === "Identifier" && node.callee.name === "Date" && node.arguments.length === 0) {
          context.report({ node, message: MESSAGE });
        }
      },
    };
  },
};
