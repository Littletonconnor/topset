// pnpm new:tool <name>: wires one MCP tool from @topset/schema's TOOLS into the
// API (RFC 0002, part 6): a thin handler in mcp/, its service function, the
// handler's entry in mcp/handlers.ts, and a case in the route and tool sweep.
import { camel, fileStem, pascal } from "./scaffold.ts";
import type { Plan } from "./scaffold.ts";

const API = "apps/api/";
export const SCHEMA_TOOLS = "packages/schema/src/mcp/tools.ts";
export const HANDLERS = `${API}src/mcp/handlers.ts`;
export const SWEEP_CASES = `${API}test/sweepCases.ts`;

/** The schema module that exports `<Pascal>Input`, as an import path from @topset/schema. */
function schemaModule(name: string, sources: Readonly<Record<string, string>>): string {
  const found = Object.entries(sources).find(([, text]) => text.includes(`export const ${pascal(name)}Input =`));
  if (found === undefined) {
    throw new Error(`No file in packages/schema/src/mcp/ exports ${pascal(name)}Input.`);
  }
  return `@topset/schema/mcp/${found[0].split("/").at(-1) ?? ""}`;
}

function handlerFile(name: string, module: string): string {
  const [Name, fn] = [pascal(name), camel(name)];
  return `// MCP tool ${name}, bound to its contract. calls.ts checks the scope and parses
// the input; the handler is one service call.
import { ${Name}Input, ${Name}Output } from "${module}";
import { ${fn} } from "../services/${fileStem(name)}.ts";
import { bind } from "./calls.ts";

export const ${fn}Tool = bind(
  { name: "${name}", input: ${Name}Input, output: ${Name}Output },
  async ({ deps, caller }, input) => ${fn}(deps, caller, input),
);
`;
}

function serviceFile(name: string, module: string): string {
  const [Name, fn] = [pascal(name), camel(name)];
  return `// The service behind MCP tool ${name}. Reads or writes only caller.athleteId's rows,
// and returns the contract's output or a Failure the model can act on.
import type { ${Name}Input, ${Name}Output } from "${module}";
import type { z } from "zod";
import type { Caller, Deps } from "./caller.ts";
import type { Failure } from "./failures.ts";

export function ${fn}(
  _deps: Deps,
  _caller: Caller,
  _input: z.output<typeof ${Name}Input>,
): Promise<z.input<typeof ${Name}Output> | Failure> {
  return Promise.reject(new Error("${name} is not built yet: return the contract's output for the caller's own rows."));
}
`;
}

export function planTool(name: string, sources: Readonly<Record<string, string>>, toolsSource: string): Plan {
  if (!toolsSource.includes(`name: "${name}"`)) {
    throw new Error(`${name} is not in ${SCHEMA_TOOLS}. Add its contract to @topset/schema first.`);
  }
  const module = schemaModule(name, sources);
  const fn = camel(name);
  return {
    files: [
      { path: `${API}src/mcp/${fileStem(name)}.ts`, content: handlerFile(name, module) },
      { path: `${API}src/services/${fileStem(name)}.ts`, content: serviceFile(name, module) },
    ],
    edits: [
      { path: HANDLERS, afterImports: true, text: `import { ${fn}Tool } from "./${fileStem(name)}.ts";` },
      { path: HANDLERS, before: "// pnpm new:tool adds each tool above this line.", text: `  ${name}: ${fn}Tool,` },
      {
        path: SWEEP_CASES,
        before: "// pnpm new:tool adds a case above this line.",
        text: `  ${name}: { arguments: () => ({}) },`,
      },
    ],
    next: [
      `Build ${fn} in ${API}src/services/${fileStem(name)}.ts; the sweep fails until it answers.`,
      `Give the sweep case in ${SWEEP_CASES} arguments that exercise the tool.`,
      `Add ${fn} to ${API}test/isolation.test.ts: one athlete never reads or writes another's rows.`,
    ],
  };
}
