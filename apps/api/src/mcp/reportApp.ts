// Serves the progress report MCP App as the resource
// ui://topset/report. save_report names it in its tool definition through
// REPORT_TOOL_META, and Claude or ChatGPT draws that tool's result with it.
//
// The server is stateless, so it cannot see whether this client supports MCP
// Apps when it lists tools. It always declares the app: a client without MCP
// Apps ignores the metadata and shows the text every tool returns.
import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import {
  REPORT_MIME,
  REPORT_RESOURCE_META,
  REPORT_TOOL_META,
  REPORT_URI,
  reportHtml,
} from "@topset/report-app/resource.ts";
import { APP_ORIGIN } from "../services/openLink.ts";

/** ChatGPT needs the app's own domain to list the app and to handle its links. */
const RESOURCE_META = { ui: { ...REPORT_RESOURCE_META.ui, domain: APP_ORIGIN } };

/** The tools a chat draws with the report: their tools/list entry names the app in _meta. */
const DRAWN_WITH_REPORT = new Set(["save_report"]);

/** The _meta of a tool drawn with the report app; undefined for the rest. */
export function toolMeta(name: string): typeof REPORT_TOOL_META | undefined {
  return DRAWN_WITH_REPORT.has(name) ? REPORT_TOOL_META : undefined;
}

export function registerReportApp(server: McpServer): void {
  server.registerResource(
    "report",
    REPORT_URI,
    {
      title: "Topset progress report",
      description:
        "Draws a weekly check-in or block review that save_report returns: stats, e1RM, hard sets, recovery.",
      mimeType: REPORT_MIME,
      _meta: RESOURCE_META,
    },
    () => ({
      contents: [{ uri: REPORT_URI, mimeType: REPORT_MIME, text: reportHtml(), _meta: RESOURCE_META }],
    }),
  );
}
