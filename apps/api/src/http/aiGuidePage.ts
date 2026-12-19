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
import { CONTACT_EMAIL, staticPage } from "./staticPage.ts";

/** The address every AI app adds. */
export const MCP_ADDRESS = "https://mcp.gettopset.app/v1";

const lifterTools = [...TOOLS, ...BODY_TOOLS, ...HOME_TOOLS].filter((tool) => tool.audience === "lifter");

const list = (tools: readonly ToolContract[]): string =>
  `<ul>${tools.map((tool) => `<li><b>${tool.title}</b></li>`).join("")}</ul>`;

const READS = list(lifterTools.filter((tool) => tool.readOnly));
const ADDS = list(lifterTools.filter((tool) => !tool.readOnly && !tool.destructive));
const REPLACES = list(lifterTools.filter((tool) => tool.destructive));

const BODY = `<h1>Topset with your AI</h1>
<p>Topset is an iPhone app for logging strength training. Connect Claude, ChatGPT or any app that takes MCP connectors, and your AI reads your workouts, programs and progress, writes check-ins, and drafts programs and changes that wait in Topset for you to accept. Topset works fully without an AI; connecting one adds to it.</p>

<h2>Before you connect</h2>
<p>Install Topset on your iPhone and sign in with your email. Your AI signs in with the same email, so it sees the training you log.</p>

<h2>Connect Claude</h2>
<ol>
<li>In Claude, open Customize › Connectors and find Topset, or choose Add custom connector and enter <b>${MCP_ADDRESS}</b>.</li>
<li>Choose Connect. A Topset page opens: sign in with the email you use in the app.</li>
<li>Choose what Claude may do, then Connect.</li>
</ol>

<h2>Connect ChatGPT</h2>
<ol>
<li>In ChatGPT on the web, open Plugins and find Topset, or add a custom MCP server with the address <b>${MCP_ADDRESS}</b> and OAuth sign-in.</li>
<li>Sign in on the Topset page with the email you use in the app.</li>
<li>Choose what ChatGPT may do, then Connect.</li>
</ol>

<h2>Other AI apps</h2>
<p>Any app that takes remote MCP connectors with OAuth sign-in can use the same address, ${MCP_ADDRESS}. In Topset, You › AI connections shows the steps for Claude, ChatGPT and Gemini.</p>

<h2>What you allow</h2>
<p>Reading your training is always on, since every tool needs it. You choose the rest when you connect: drafting programs and changes, logging workouts you describe, saving check-ins and notes, posting findings to your Home, and reading Apple Health sleep and recovery, which is off unless you tick it. Change any of it, or disconnect, in Topset under You › AI connections.</p>

<h2>What your AI can read</h2>
${READS}

<h2>What your AI can add</h2>
<p>Each shows in Topset with the AI's name, and you can undo it.</p>
${ADDS}

<h2>What your AI can change</h2>
<p>Drafts wait in Topset until you accept them. A new draft replaces the AI's earlier pending one, and a saved check-in replaces its earlier one for the same week. Nothing your AI does deletes a set you logged.</p>
${REPLACES}

<h2>Things to ask</h2>
<ul>
<li>How did my training go this week?</li>
<li>Why has my bench stalled, and what should I change?</li>
<li>Build me a four-day upper/lower program for the next eight weeks.</li>
<li>I slept badly. Make today's session lighter.</li>
<li>Log the run and push-ups I did at the hotel this morning.</li>
</ul>

<h2>Privacy</h2>
<p>Your AI app is a separate company, and its own privacy policy covers what you share with it. Topset sends it only what you allowed, and never your progress photos. Topset runs no AI model of its own. See the <a href="/privacy">privacy policy</a>.</p>

<h2>Help</h2>
<p>Write to <a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a>, or see <a href="/support">Help</a>.</p>`;

/** The whole guide. */
export function aiGuidePage(): string {
  return staticPage("Topset with your AI", BODY);
}

export function aiGuideRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/ai", (c) => c.html(aiGuidePage()));
  return app;
}
