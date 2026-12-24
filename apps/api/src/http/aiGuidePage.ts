// The guide at /ai: how to connect Topset to Claude, ChatGPT or any app that
// takes MCP connectors, what the AI may see and do, and what to ask it. The
// directories in Claude and ChatGPT link here as Topset's documentation, so
// the tool list comes from the tool contracts and can't drift from the server.
// Plain HTML, no script.
import { BODY_TOOLS } from "@topset/schema/mcp/bodyTools.ts";
import { HOME_TOOLS } from "@topset/schema/mcp/homeTools.ts";
import { TOOLS } from "@topset/schema/mcp/tools.ts";
import type { ToolContract } from "@topset/schema/mcp/toolContract.ts";
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { fold, staticPage } from "./staticPage.ts";

/** The address every AI app adds. */
export const MCP_ADDRESS = "https://mcp.gettopset.app/v1";

const lifterTools = [...TOOLS, ...BODY_TOOLS, ...HOME_TOOLS].filter((tool) => tool.audience === "lifter");

const list = (tools: readonly ToolContract[]): string =>
  `<ul>${tools.map((tool) => `<li>${tool.title}</li>`).join("")}</ul>`;

const READS = list(lifterTools.filter((tool) => tool.readOnly));
const ADDS = list(lifterTools.filter((tool) => !tool.readOnly && !tool.destructive));
const REPLACES = list(lifterTools.filter((tool) => tool.destructive));

const steps = (...each: readonly string[]): string =>
  `<ol class="card steps">${each.map((step) => `<li>${step}</li>`).join("")}</ol>`;

const ALLOWED = [
  fold("What your AI can read", READS),
  fold("What your AI can add", `<p>Each shows in Topset with the AI's name, and you can undo it.</p>${ADDS}`),
  fold(
    "What your AI can change",
    `<p>Programs always wait in Topset until you accept them. One-off changes to a day do too, unless you turn on Accept small tweaks automatically. A new draft replaces the AI's earlier pending one, and a saved recap replaces its earlier one for the same week. Nothing your AI does deletes a set you logged.</p>${REPLACES}`,
  ),
].join("");

const BODY = `<h1>Topset with your AI</h1>
<p>Connect Claude, ChatGPT or another AI app, and it can read your training, write your weekly recaps and draft programs. Programs always wait in Topset for you to accept. Topset works fully without an AI; connecting one adds to it.</p>

<h2>Connect it</h2>
<p>Sign in to Topset on your iPhone with your email first. Your AI signs in with the same email, so it sees the training you log. Every AI app adds this one address:</p>
<code class="address">${MCP_ADDRESS}</code>

<h2>Claude</h2>
${steps(
  "Open Customize › Connectors and find Topset, or choose Add custom connector and enter the address.",
  "Choose Connect, then sign in on the Topset page with the email you use in the app.",
  "Choose what Claude may do, then Connect.",
)}

<h2>ChatGPT</h2>
${steps(
  "On the web, open Plugins and find Topset, or add a custom MCP server with the address and OAuth sign-in.",
  "Sign in on the Topset page with the email you use in the app.",
  "Choose what ChatGPT may do, then Connect.",
)}

<h2>Other AI apps</h2>
<p>Any app that takes remote MCP connectors with OAuth sign-in uses the same address. In Topset, You › AI connections shows the steps for each app.</p>

<h2>Things to ask</h2>
<ul>
<li>How did my training go this week?</li>
<li>Why has my bench stalled, and what should I change?</li>
<li>Build me a four-day upper/lower program for the next eight weeks.</li>
<li>I slept badly. Make today's session lighter.</li>
<li>Log the run and push-ups I did at the hotel this morning.</li>
</ul>

<h2>What you allow</h2>
<p>Reading your training is always on, since every tool needs it. You choose the rest when you connect, and Apple Health is off unless you tick it. Change any of it, or disconnect, in Topset under You › AI connections.</p>
<div class="card">${ALLOWED}</div>

<h2>Privacy</h2>
<p>Your AI app is a separate company, and its own privacy policy covers what you share with it. Topset sends it only what you allowed, and never your progress photos. Topset runs no AI model of its own. See the <a href="/privacy">privacy policy</a>.</p>`;

/** The whole guide. */
export function aiGuidePage(): string {
  return staticPage("Topset with your AI", BODY);
}

export function aiGuideRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/ai", (c) => c.html(aiGuidePage()));
  return app;
}
