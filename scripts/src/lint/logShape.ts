// A log line can be searched, counted and sent to crash reporting only when
// it has one shape (RFC 0015, part 4): a level, a fixed message and an object
// of snake_case fields that say nothing about the lifter. This checks every
// `logger.log(...)` in the API, and every `addToEvent(...)`, which adds to a
// request's one log line.
import { logKeyProblem } from "../logKeys.ts";
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

const LEVELS = new Set(["debug", "info", "warn", "error"]);
const PHRASE = /^[a-z][a-z0-9 -]*$/u;

interface Node {
  readonly type: string;
  readonly range: [number, number];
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

function stringLiteral(node: unknown): string | null {
  return isNode(node) && node.type === "Literal" && typeof node.value === "string" ? node.value : null;
}

function keyName(property: Node): string | null {
  const key = property.key;
  if (!isNode(key) || property.computed === true) {
    return null;
  }
  return key.type === "Identifier" && typeof key.name === "string" ? key.name : stringLiteral(key);
}

/** `...addedToEvent()`: the request's own fields, each checked where addToEvent added it. */
function isEventSpread(property: Node): boolean {
  const { argument } = property;
  return (
    property.type === "SpreadElement" &&
    isNode(argument) &&
    argument.type === "CallExpression" &&
    isNode(argument.callee) &&
    argument.callee.name === "addedToEvent"
  );
}

/** Problems with the fields object: spreads, computed keys and keys that fail logKeyProblem. */
function fieldProblems(fields: unknown): [Node, string][] {
  if (!isNode(fields)) {
    return [];
  }
  if (fields.type !== "ObjectExpression" || !Array.isArray(fields.properties)) {
    return [[fields, "Pass log fields as an object literal, so each key can be checked here."]];
  }
  return fields.properties.filter(isNode).flatMap((property): [Node, string][] => {
    if (isEventSpread(property)) {
      return [];
    }
    const name = property.type === "Property" ? keyName(property) : null;
    if (name === null) {
      return [[property, "Name each log field in the object literal: no spreads or computed keys."]];
    }
    const problem = logKeyProblem(name);
    return problem === null ? [] : [[property, problem]];
  });
}

/** addToEvent takes an object literal, or a choice between two. */
function addProblems(fields: unknown): [Node, string][] {
  return isNode(fields) && fields.type === "ConditionalExpression"
    ? [...fieldProblems(fields.consequent), ...fieldProblems(fields.alternate)]
    : fieldProblems(fields);
}

function callProblems(args: readonly unknown[]): [Node, string][] {
  const [level, message, fields] = args;
  const problems: [Node, string][] = [];
  if (isNode(level) && !LEVELS.has(stringLiteral(level) ?? "")) {
    problems.push([level, 'The level is a literal: "debug", "info", "warn" or "error".']);
  }
  const text = stringLiteral(message);
  if (isNode(message) && (text === null || !PHRASE.test(text))) {
    problems.push([
      message,
      'The message is a fixed lowercase phrase naming the event, such as "tool failed". Put values in the fields.',
    ]);
  }
  return [...problems, ...fieldProblems(fields)];
}

export const logShape: Rule = {
  meta: {
    type: "problem",
    docs: { description: "Every API log line has a fixed message and safe, snake_case fields." },
  },
  create(context) {
    const path = repoPath(context.filename);
    if (isTest(path) || !path.startsWith("apps/api/src/")) {
      return {};
    }
    return {
      CallExpression(node) {
        const { callee } = node;
        if (callee.type === "Identifier" && callee.name === "addToEvent") {
          for (const [at, message] of addProblems(node.arguments[0])) {
            context.report({ node: at, message });
          }
          return;
        }
        if (callee.type !== "MemberExpression" || callee.property.type !== "Identifier") {
          return;
        }
        if (callee.property.name !== "log" || !isLogger(callee.object)) {
          return;
        }
        for (const [at, message] of callProblems(node.arguments)) {
          context.report({ node: at, message });
        }
      },
    };
  },
};
