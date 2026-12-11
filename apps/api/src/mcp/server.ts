// The MCP server, stateless (RFC 0012, part 2): each request builds a server
// for its caller, answers through the web-standard Streamable HTTP transport,
// and closes. Tools are registered from @topset/schema's TOOLS as they are built.
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { WebStandardStreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/webStandardStreamableHttp.js";
import type { Caller, Deps } from "../services/caller.ts";
import { registerReportApp } from "./report-app.ts";

export const SERVER_INFO = { name: "topset", version: "0.1.0" } as const;

/** Builds the server for one caller. Tool handlers will close over deps and caller. */
function buildServer(_deps: Deps, _caller: Caller): McpServer {
  const server = new McpServer(SERVER_INFO, { capabilities: { tools: {}, resources: {} } });
  registerReportApp(server);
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
