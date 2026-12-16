// The terms of use at /terms: what Topset is, what it asks of a lifter, and
// what it can't promise. Linked from Welcome, You › About and the App Store.
// Plain HTML, no script, styled like the privacy page.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";

/** The date this text last changed. Update it with every change to the text. */
const UPDATED = "16 December 2026";

const STYLE = `:root{color-scheme:dark light;--bg:#000;--ink:#fff;--ink2:rgba(235,235,245,.62)}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--ink:#000;--ink2:rgba(60,60,67,.78)}}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif}
main{max-width:640px;margin:0 auto;padding:48px 20px 64px}h1{font-size:32px;line-height:1.15;margin:0 0 4px}
h2{font-size:20px;margin:32px 0 8px}p,li{color:var(--ink2)}p{margin:0 0 12px}ul{margin:0 0 12px;padding-left:20px}li{margin:0 0 6px}b{color:var(--ink)}a{color:inherit}`;

const BODY = `<h1>Terms of use</h1><p>Updated ${UPDATED}</p>
<p>These terms cover the Topset app and its server. By using Topset you agree to them. The <a href="/privacy">privacy policy</a> says what Topset keeps and why.</p>

<h2>What Topset is</h2>
<p>Topset is a strength-training log. It records the workouts you do and suggests weights from rules about your own past sets. It is not medical advice and doesn't know your body the way a doctor or coach does.</p>

<h2>Train at your own risk</h2>
<ul>
<li>Check with a doctor before you start training, and stop if something hurts.</li>
<li>Suggested weights are estimates. You decide what goes on the bar, and you're responsible for lifting it safely, with a spotter or safeties when you need them.</li>
</ul>

<h2>Your account and your data</h2>
<ul>
<li>Your training is yours. Export it any time from You › Your data › Export, and delete it from You › Account.</li>
<li>Keep your sign-in to yourself. You're responsible for what's done with your account.</li>
<li>Don't use Topset to break the law, attack the service or reach other people's data.</li>
</ul>

<h2>Your AI</h2>
<p>If you connect an AI app, it's a separate service under its own terms. Topset sends it only what you allowed when you connected it, and nothing an AI writes changes your training until you accept it in Topset. Topset isn't responsible for what an AI app says.</p>

<h2>The service</h2>
<ul>
<li>Topset is offered as it is. Logging works offline, but syncing needs the server, which can be down at times.</li>
<li>Topset may change or end features. If Topset closes, you'll get notice and time to export your data.</li>
<li>To the extent the law allows, Topset isn't liable for injuries, lost data or other losses from using the app.</li>
</ul>

<h2>Changes and questions</h2>
<p>When these terms change, the date above changes, and the app tells you about anything important. Write to us from Topset › You › Send feedback.</p>`;

/** The whole terms page. */
export function termsPage(): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Terms · Topset</title><style>${STYLE}</style></head><body><main>${BODY}</main></body></html>`;
}

export function termsRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/terms", (c) => c.html(termsPage()));
  return app;
}
