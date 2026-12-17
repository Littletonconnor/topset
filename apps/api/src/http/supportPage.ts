// Help at /support: how to reach Topset and the answers people ask for most.
// The App Store's support link and You › About › Help open it. Plain HTML,
// no script.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { CONTACT_EMAIL, staticPage } from "./staticPage.ts";

const BODY = `<h1>Help</h1>
<p>Write to <a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a>, or from Topset › You › Send feedback. Every message is read.</p>

<h2>Common questions</h2>

<h3>Do I need an AI to use Topset?</h3>
<p>No. Topset logs your workouts, works out each lift's next weight from your own sets, and shows your records and progress on its own. Connecting an AI only adds to that.</p>

<h3>How do I connect my AI?</h3>
<p>In Topset, open You › AI connections, pick your app and follow its three steps. You add one address, mcp.gettopset.app/v1, in Claude, ChatGPT, Gemini or any app that takes MCP connectors, then approve what it may see.</p>

<h3>What can my AI see and change?</h3>
<p>It reads the training you allowed when you connected it. It can propose programs and changes, which wait in Topset until you accept them, and you can undo any change. It never sees your progress photos. Disconnect it any time in You › AI connections.</p>

<h3>Does Topset need a signal at the gym?</h3>
<p>No. Every set saves on your iPhone first and syncs once you're back online.</p>

<h3>How do I change the weight unit?</h3>
<p>You › Units and equipment.</p>

<h3>How do I bring my history from another app?</h3>
<p>Export a file from the other app, then share it to Topset or open You › Your data › Import history.</p>

<h3>How do I take my data out?</h3>
<p>You › Your data › Export saves everything as a CSV or JSON file.</p>

<h3>How do I delete my account?</h3>
<p>You › Account › Delete account removes your account and all your training from Topset's server for good.</p>

<h2>More</h2>
<p><a href="/privacy">Privacy policy</a> · <a href="/terms">Terms of use</a></p>`;

/** The whole help page. */
export function supportPage(): string {
  return staticPage("Help", BODY);
}

export function supportRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/support", (c) => c.html(supportPage()));
  return app;
}
