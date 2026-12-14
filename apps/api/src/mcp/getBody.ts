// MCP tool get_body, bound to its contract. calls.ts checks the scope and parses
// the input; the handler is one service call.
import { GetBodyInput, GetBodyOutput } from "@topset/schema/mcp/readBody.ts";
import { getBody } from "../services/getBody.ts";
import { bind } from "./calls.ts";

export const getBodyTool = bind(
  { name: "get_body", input: GetBodyInput, output: GetBodyOutput },
  async ({ deps, caller }, input) => getBody(deps, caller, input),
);
