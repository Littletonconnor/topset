// A service that reaches the database acts for one caller, so every query can be scoped to that caller's rows.
import { isTest, repoPath } from "./rule.ts";
import type { Rule } from "./rule.ts";

interface Param {
  readonly type: string;
  readonly typeAnnotation?: { readonly typeAnnotation: { readonly type: string; readonly typeName?: unknown } } | null;
}

/** The parameter's declared type name, such as Deps in `deps: Deps`. */
function typeName(param: Param | undefined): string | undefined {
  const annotation = param?.typeAnnotation?.typeAnnotation;
  if (annotation?.type !== "TSTypeReference") {
    return undefined;
  }
  const name = annotation.typeName;
  return typeof name === "object" && name !== null && "name" in name && typeof name.name === "string"
    ? name.name
    : undefined;
}

function allowList(options: readonly unknown[]): ReadonlySet<string> {
  const [first] = options;
  if (typeof first === "object" && first !== null && "allow" in first && Array.isArray(first.allow)) {
    return new Set(first.allow.filter((name): name is string => typeof name === "string"));
  }
  return new Set();
}

function message(name: string): string {
  return `${name} takes Deps, so it reaches the database: make its second parameter \`caller: Caller\` and scope every query to caller.athleteId. A function that truly acts for no one is named in this rule's allow list in oxlint.config.ts, with the reason.`;
}

export const serviceCaller: Rule = {
  meta: {
    type: "problem",
    docs: { description: "A service that takes Deps takes a Caller next." },
    schema: [
      {
        type: "object",
        properties: { allow: { type: "array", items: { type: "string" } } },
        additionalProperties: false,
      },
    ],
  },
  create(context) {
    const path = repoPath(context.filename);
    if (isTest(path) || !path.startsWith("apps/api/src/services/")) {
      return {};
    }
    const allowed = allowList(context.options);
    return {
      FunctionDeclaration(node) {
        const name = node.id?.name ?? "This function";
        const exported = node.parent.type === "ExportNamedDeclaration";
        const [deps, caller] = node.params;
        if (exported && typeName(deps) === "Deps" && typeName(caller) !== "Caller" && !allowed.has(name)) {
          context.report({ node, message: message(name) });
        }
      },
    };
  },
};
