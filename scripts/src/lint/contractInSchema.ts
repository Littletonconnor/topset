// Request and reply shapes are the API contract, so they live in packages/schema where every generator sees them.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const MESSAGE =
  "Object shapes in routes and tools are the API contract. Define this one in packages/schema, so OpenAPI, the MCP tool list and the Swift types include it, and import it from the file that defines it.";

export const contractInSchema: Rule = {
  meta: { type: "problem", docs: { description: "Routes and tools import their shapes from packages/schema." } },
  create(context) {
    const path = repoPath(context.filename);
    if (isTest(path) || !/^apps\/api\/src\/(?:http|mcp)\//.test(path)) {
      return {};
    }
    return {
      CallExpression(node) {
        const { callee } = node;
        if (
          callee.type === "MemberExpression" &&
          callee.object.type === "Identifier" &&
          callee.object.name === "z" &&
          callee.property.type === "Identifier" &&
          callee.property.name === "object"
        ) {
          context.report({ node, message: MESSAGE });
        }
      },
    };
  },
};
