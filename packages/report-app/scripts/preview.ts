// Writes a local preview: a stand-in chat app that loads report.html in a
// sandboxed iframe and plays the host's side of the MCP Apps handshake with a
// fixture. Open the printed file in a browser; pick the fixture, theme and
// width with ?fixture=block&theme=dark&width=380.
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const ROOT = new URL("../", import.meta.url);
const report = readFileSync(new URL("report.html", ROOT), "utf8");
const fixtureDir = new URL("fixtures/", ROOT);
function readFixture(name: string): unknown {
  return JSON.parse(readFileSync(new URL(name, fixtureDir), "utf8"));
}

const fixtures = Object.fromEntries(
  readdirSync(fixtureDir)
    .filter((name) => name.endsWith(".json"))
    .map((name) => [name.replace(/\.json$/, ""), readFixture(name)]),
);

const host = `
const params = new URLSearchParams(location.search);
const theme = params.get("theme") ?? "light";
const fixture = FIXTURES[params.get("fixture") ?? "weekly"];
document.documentElement.dataset.theme = theme;
document.getElementById("chat").style.width = (params.get("width") ?? "680") + "px";
const frame = document.getElementById("app");
const log = (line) => { document.getElementById("log").textContent += line + "\\n"; };
const send = (message) => frame.contentWindow.postMessage({ jsonrpc: "2.0", ...message }, "*");
window.addEventListener("message", (event) => {
  if (event.source !== frame.contentWindow) return;
  const { id, method, params: body } = event.data;
  if (method === "ui/initialize") {
    send({ id, result: { protocolVersion: "2026-01-26", hostInfo: { name: "preview", version: "1" },
      hostCapabilities: { openLinks: {} },
      hostContext: { theme, locale: params.get("locale") ?? "en-US", platform: "web", displayMode: "inline" } } });
  } else if (method === "ui/notifications/initialized") {
    send({ method: "ui/notifications/tool-input", params: { arguments: {} } });
    send({ method: "ui/notifications/tool-result", params: {
      content: [{ type: "text", text: fixture.message }], structuredContent: fixture } });
  } else if (method === "ui/notifications/size-changed") {
    frame.style.height = body.height + "px";
  } else if (method === "ui/open-link") {
    log("open-link " + body.url); send({ id, result: {} });
  } else if (method) log(method);
});
frame.srcdoc = REPORT;
`;

const page = `<!doctype html>
<html><head><meta charset="utf-8"><title>Topset report preview</title>
<style>
body { margin: 0; padding: 32px; font: 14px system-ui; background: #ffffff; color: #1a1a1a; }
[data-theme="dark"] body { background: #262624; color: #f5f5f0; }
#chat { margin: 0 auto; }
#app { display: block; width: 100%; height: 200px; border: 0; }
#log { font: 12px ui-monospace, monospace; opacity: .6; white-space: pre-wrap; }
</style></head>
<body><div id="chat"><iframe id="app" sandbox="allow-scripts" title="Topset report"></iframe><pre id="log"></pre></div>
<script>const FIXTURES = ${JSON.stringify(fixtures)};
const REPORT = ${JSON.stringify(report).replaceAll("</", String.raw`<\/`)};
${host}</script></body></html>`;

const dir = join(tmpdir(), "topset-report-preview");
mkdirSync(dir, { recursive: true });
const file = join(dir, "index.html");
writeFileSync(file, page);
console.log(`file://${file}?fixture=${Object.keys(fixtures).join("|")}&theme=light|dark&width=680`);
