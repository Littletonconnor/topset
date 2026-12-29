// The terms of use at /terms: what Topset is, what it asks of a lifter, and
// what it can't promise. Linked from Welcome, You › About and the App Store.
// Plain HTML, no script.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { CONTACT_EMAIL, staticPage } from "./staticPage.ts";

/** The date this text last changed. Update it with every change to the text. */
const UPDATED = "28 December 2026";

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
<p>If you connect an AI app, it's a separate service under its own terms. Topset sends it only what you allowed when you connected it, and it never changes a set you logged. Programs an AI writes always wait until you accept them in Topset. One-off changes to a day do too, unless you turn on Accept small tweaks automatically. Topset isn't responsible for what an AI app says.</p>

<h2>Paying</h2>
<ul>
<li>If you subscribe, Apple charges your Apple Account at the price the app showed you, after any free time it offered.</li>
<li>The subscription renews by itself until you cancel it, at least 24 hours before the period ends, in iPhone Settings › your name › Subscriptions. You keep Topset until the time you paid for is over.</li>
<li>Apple handles refunds, at reportaproblem.apple.com. Deleting your account doesn't cancel a subscription, so cancel it first.</li>
<li>Exporting your training and deleting your account stay open without a subscription.</li>
</ul>

<h2>The service</h2>
<ul>
<li>Topset is offered as it is. Logging works offline, but syncing needs the server, which can be down at times.</li>
<li>Topset may change or end features. If Topset closes, you'll get notice and time to export your data.</li>
<li>To the extent the law allows, Topset isn't liable for injuries, lost data or other losses from using the app.</li>
</ul>

<h2>Changes and questions</h2>
<p>When these terms change, the date above changes, and the app tells you about anything important. Write to <a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a>, or from Topset › You › Send feedback.</p>`;

/** The whole terms page. */
export function termsPage(): string {
  return staticPage("Terms", BODY);
}

export function termsRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/terms", (c) => c.html(termsPage()));
  return app;
}
