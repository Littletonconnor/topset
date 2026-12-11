// The MCP server, stateless (RFC 0012, part 2): each request builds a server
// for its caller, answers through the web-standard Streamable HTTP transport,
// and closes. Tools are registered from @topset/schema's TOOLS, for each one
// that has a handler in handlers.ts, so the shapes an AI sees are the contract's.
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { WebStandardStreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/webStandardStreamableHttp.js";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import type { ToolContract } from "@topset/schema/mcp/tools.ts";
import { z } from "zod";
import type { Caller, Deps } from "../services/caller.ts";
import { TOOL_HANDLERS } from "./handlers.ts";
import { registerReportApp } from "./reportApp.ts";
import type { ToolHandler } from "./handlers.ts";

export const SERVER_INFO = { name: "topset", version: "0.1.0" } as const;

/** Every tool output is an object; MCP carries it as structuredContent. */
const StructuredContent = z.record(z.string(), z.unknown());

function annotations(tool: ToolContract) {
  return tool.readOnly ? { readOnlyHint: true } : { readOnlyHint: false, destructiveHint: false, idempotentHint: true };
}

function register(server: McpServer, tool: ToolContract, run: (input: unknown) => Promise<unknown>): void {
  const config = { description: tool.description, inputSchema: tool.input, outputSchema: tool.output };
  server.registerTool(tool.name, { ...config, annotations: annotations(tool) }, async (input: unknown) => {
    const output = await run(input);
    const structuredContent = StructuredContent.parse(tool.output.parse(output));
    return { structuredContent, content: [{ type: "text" as const, text: JSON.stringify(structuredContent) }] };
  });
}

/** Builds the server for one caller; each handler closes over deps and caller. */
function buildServer(deps: Deps, caller: Caller): McpServer {
  const server = new McpServer(SERVER_INFO, { capabilities: { tools: {}, resources: {} } });
  registerReportApp(server);
  for (const tool of TOOLS) {
    const handler: ToolHandler | undefined = TOOL_HANDLERS[tool.name];
    if (handler !== undefined) {
      register(server, tool, async (input) => handler(deps, caller, input));
    }
  }
  return server;
}

export function mcpHandler(deps: Deps) {
  return async (request: Request, caller: Caller): Promise<Response> => {
    const server = buildServer(deps, caller);
    // No sessionIdGenerator: stateless. JSON replies: no tool streams yet.
    const transport = new WebStandardStreamableHTTPServerTransport({ enableJsonResponse: true });
    await server.connect(transport);
    try {
      return await transport.handleRequest(request);
    } finally {
      await server.close();
    }
  };
}
