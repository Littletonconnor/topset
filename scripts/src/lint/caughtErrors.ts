// An error the API catches either goes on, or is logged where it was caught,
// so it reaches crash reporting (RFC 0015, part 7). A catch that binds the
// error must throw or call `.log(`; a failure that is part of normal use, such
// as input that does not parse, is caught without binding it: `catch { ... }`.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const HANDLED = /\bthrow\b|\.log\(/u;

const MESSAGE =
  'A caught error is rethrown, or logged with logger.log("error", "<what failed>", { err }) so it reaches crash reporting. ' +
  "A failure that is part of normal use (input that does not parse) is caught without naming the error: `catch { ... }`.";

interface Ranged {
  readonly range: [number, number];
}

export const caughtErrors: Rule = {
  meta: { type: "problem", docs: { description: "A caught error is rethrown or logged, never dropped." } },
  create(context) {
    const path = repoPath(context.filename);
    if (isTest(path) || !path.startsWith("apps/api/src/")) {
      return {};
    }
    const handles = (body: Ranged | null) =>
      body !== null && HANDLED.test(context.sourceCode.text.slice(body.range[0], body.range[1]));
    return {
      CatchClause(node) {
        if (node.param !== null && !handles(node.body)) {
          context.report({ node, message: MESSAGE });
        }
      },
      CallExpression(node) {
        const { callee } = node;
        const [handler] = node.arguments;
        const isCatch =
          callee.type === "MemberExpression" &&
          callee.property.type === "Identifier" &&
          callee.property.name === "catch";
        const takesError =
          handler !== undefined &&
          (handler.type === "ArrowFunctionExpression" || handler.type === "FunctionExpression") &&
          handler.params.length > 0;
        if (isCatch && takesError && !handles(handler.body)) {
          context.report({ node: handler, message: MESSAGE });
        }
      },
    };
  },
};
