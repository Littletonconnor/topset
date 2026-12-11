// Serves the progress report MCP App (RFC 0013) as the resource
// ui://topset/report. save_report names it in its tool definition through
// REPORT_TOOL_META, and Claude or ChatGPT draws that tool's result with it.
//
// The server is stateless, so it cannot see whether this client supports MCP
// Apps when it lists tools. It always declares the app: a client without MCP
// Apps ignores the metadata and shows the text every tool returns.
import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { REPORT_MIME, REPORT_RESOURCE_META, REPORT_URI, reportHtml } from "@topset/report-app/resource.ts";

export function registerReportApp(server: McpServer): void {
  server.registerResource(
    "report",
    REPORT_URI,
    {
      title: "Topset progress report",
      description:
        "Draws a weekly check-in or block review that save_report returns: stats, e1RM, hard sets, recovery.",
      mimeType: REPORT_MIME,
      _meta: REPORT_RESOURCE_META,
    },
    () => ({
      contents: [{ uri: REPORT_URI, mimeType: REPORT_MIME, text: reportHtml(), _meta: REPORT_RESOURCE_META }],
    }),
  );
}
