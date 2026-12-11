// How the MCP server serves this app: the ui:// address, the MCP Apps MIME
// type, the sandbox settings, and the built HTML. Server-side only; nothing
// here ships in the HTML.
import { readFileSync } from "node:fs";

export const REPORT_URI = "ui://topset/report";
export const REPORT_MIME = "text/html;profile=mcp-app";

/**
 * The report fetches nothing and embeds nothing, so it asks for no origins:
 * the host's restrictive default CSP applies. It draws its own frame, so it
 * asks the host for no border.
 */
export const REPORT_RESOURCE_META = {
  ui: { csp: { connectDomains: [], resourceDomains: [] }, prefersBorder: false },
};

/** Goes on save_report's tool definition, so hosts draw its result with this app. */
export const REPORT_TOOL_META = { ui: { resourceUri: REPORT_URI } };

let cached: string | null = null;

/** The built app (`pnpm gen` writes it), read once per process. */
export function reportHtml(): string {
  cached ??= readFileSync(new URL("../report.html", import.meta.url), "utf8");
  return cached;
}
