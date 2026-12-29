// MCP tool list_early_access, bound to its contract. calls.ts checks the scope and parses
// the input; the handler is one service call.
import { ListEarlyAccessInput, ListEarlyAccessOutput } from "@topset/schema/mcp/earlyAccess.ts";
import { listEarlyAccess } from "../services/earlyAccess.ts";
import { bind } from "./calls.ts";

export const listEarlyAccessTool = bind(
  { name: "list_early_access", input: ListEarlyAccessInput, output: ListEarlyAccessOutput },
  async ({ deps, caller }, input) => listEarlyAccess(deps, caller, input),
);
