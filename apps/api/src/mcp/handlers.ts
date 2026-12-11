// Every MCP tool the server answers, by name. A handler is thin: it parses the
// input with the tool's schema, calls one service, and returns the contract's
// output (RFC 0002, part 1). `pnpm new:tool <name>` adds an entry here.
import type { Caller, Deps } from "../services/caller.ts";

export type ToolHandler = (deps: Deps, caller: Caller, input: unknown) => Promise<unknown>;

export const TOOL_HANDLERS: Readonly<Record<string, ToolHandler>> = {
  // pnpm new:tool adds each tool above this line.
};
