// An error the API catches either goes on, or is logged where it was caught,
// so it reaches crash reporting (RFC 0015, part 7). A catch that binds the
// error must, on every path, throw or call `logger.log(...)`; the one
// conditional allowed is a guard that rethrows everything but an expected
// type (`if (!(error instanceof Rollback)) throw error;`). A failure that is
// part of normal use, such as input that does not parse, is caught without
// binding it: `catch { ... }`.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const MESSAGE =
  'A caught error is rethrown, or logged with logger.log("error", "<what failed>", { err }) so it reaches crash reporting. ' +
  "A failure that is part of normal use (input that does not parse) is caught without naming the error: `catch { ... }`.";

interface Node {
  readonly type: string;
  readonly [key: string]: unknown;
}

const isNode = (value: unknown): value is Node =>
  typeof value === "object" && value !== null && "type" in value && typeof value.type === "string";

/** `logger` or `<anything>.logger`: the API's Logger, by the name it is always given. */
function isLogger(object: unknown): boolean {
  if (!isNode(object)) {
    return false;
  }
  if (object.type === "Identifier") {
    return object.name === "logger";
  }
  return object.type === "MemberExpression" && isNode(object.property) && object.property.name === "logger";
}

/** `logger.log(...)`, awaited or not. */
function isLoggerCall(expression: unknown): boolean {
  const call = isNode(expression) && expression.type === "AwaitExpression" ? expression.argument : expression;
  if (!isNode(call) || call.type !== "CallExpression" || !isNode(call.callee)) {
    return false;
  }
  const { callee } = call;
  return (
    callee.type === "MemberExpression" &&
    isLogger(callee.object) &&
    isNode(callee.property) &&
    callee.property.name === "log"
  );
}

/** `!(x instanceof Y)`: true for every error but the expected type. */
function isUnexpectedGuard(test: unknown): boolean {
  if (!isNode(test) || test.type !== "UnaryExpression" || test.operator !== "!") {
    return false;
  }
  return isNode(test.argument) && test.argument.type === "BinaryExpression" && test.argument.operator === "instanceof";
}

/** Whether this statement throws or logs on every path through it. */
function handles(statement: unknown): boolean {
  if (!isNode(statement)) {
    return false;
  }
  if (statement.type === "ThrowStatement") {
    return true;
  }
  if (statement.type === "ExpressionStatement") {
    return isLoggerCall(statement.expression);
  }
  if (statement.type === "BlockStatement") {
    return Array.isArray(statement.body) && statement.body.some(handles);
  }
  return statement.type === "IfStatement" && handles(statement.consequent) && handles(statement.alternate);
}

/** A guard that rethrows every unexpected error, leaving only the expected type to handle here. */
function guards(statement: unknown): boolean {
  return (
    isNode(statement) &&
    statement.type === "IfStatement" &&
    isUnexpectedGuard(statement.test) &&
    handles(statement.consequent)
  );
}

function bodyHandles(body: unknown): boolean {
  if (!isNode(body)) {
    return false;
  }
  if (body.type !== "BlockStatement") {
    return isLoggerCall(body);
  }
  return Array.isArray(body.body) && body.body.some((statement) => handles(statement) || guards(statement));
}

export const caughtErrors: Rule = {
  meta: { type: "problem", docs: { description: "A caught error is rethrown or logged, never dropped." } },
  create(context) {
    const path = repoPath(context.filename);
    if (isTest(path) || !path.startsWith("apps/api/src/")) {
      return {};
    }
    return {
      CatchClause(node) {
        if (node.param !== null && !bodyHandles(node.body)) {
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
        if (isCatch && takesError && !bodyHandles(handler.body)) {
          context.report({ node: handler, message: MESSAGE });
        }
      },
    };
  },
};
