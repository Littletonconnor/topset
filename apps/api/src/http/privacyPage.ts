// The privacy policy at /privacy: what Topset keeps, where, who else handles
// it, and how a lifter takes it out or deletes it. TestFlight's external
// testing and the App Store both link here. Plain HTML, no script.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";

/** The date this text last changed. Update it with every change to the text. */
const UPDATED = "16 December 2026";

const STYLE = `:root{color-scheme:dark light;--bg:#000;--ink:#fff;--ink2:rgba(235,235,245,.62)}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--ink:#000;--ink2:rgba(60,60,67,.78)}}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif}
main{max-width:640px;margin:0 auto;padding:48px 20px 64px}h1{font-size:32px;line-height:1.15;margin:0 0 4px}
h2{font-size:20px;margin:32px 0 8px}p,li{color:var(--ink2)}p{margin:0 0 12px}ul{margin:0 0 12px;padding-left:20px}li{margin:0 0 6px}b{color:var(--ink)}`;

const BODY = `<h1>Privacy</h1><p>Updated ${UPDATED}</p>
<p>Topset is a strength-training log. It keeps your training so you can see your progress and, if you choose, let your own AI read it. Topset never sells your data, shows ads or tracks you across other apps.</p>

<h2>What Topset keeps</h2>
<ul>
<li><b>Your account:</b> the email address you sign in with, or the private relay address Sign in with Apple gives Topset.</li>
<li><b>Your training:</b> workouts, sets, programs, notes, goals, settings and the exercises you add.</li>
<li><b>Apple Health readings, only if you allow them:</b> sleep, resting heart rate and heart rate variability, and your body weight. Topset also saves your finished workouts to Health.</li>
<li><b>Feedback you send</b> from the app, with the app version and device model.</li>
<li><b>Crash and error reports:</b> what went wrong in the app or on the server, with the app version and device model. They never include your email, your name, your training or your Health readings.</li>
</ul>

<h2>Where it lives</h2>
<p>Everything you log is saved on your iPhone first, so the app works offline. It then syncs to Topset's server, hosted by Railway, and its database, hosted by Supabase, both in the western United States.</p>

<h2>Who else handles it</h2>
<ul>
<li><b>Supabase</b> stores the database and handles sign-in.</li>
<li><b>Railway</b> runs Topset's server.</li>
<li><b>Resend</b> sends the sign-in code emails.</li>
<li><b>Sentry</b> receives crash and error reports.</li>
<li><b>Apple</b> provides Sign in with Apple, Apple Health and TestFlight.</li>
</ul>
<p>Each handles your data only to provide its part of Topset.</p>

<h2>Your AI</h2>
<p>Topset doesn't run an AI of its own. If you connect an AI app such as Claude or ChatGPT, Topset sends that app your training: workouts, programs, lifts, goals, body weight and settings. The connect page names the app and asks before anything more is shared. Apple Health readings (sleep, resting heart rate and HRV) are sent only if you tick that box, which starts unticked. That app is a separate company, and its own privacy policy covers what it does with your data. Topset never shares Health data for advertising. You can change what an AI may see, or disconnect it, any time in Topset › You › AI connections.</p>

<h2>Your choices</h2>
<ul>
<li><b>Export:</b> download all your training as a file from Topset › You › Your data › Export.</li>
<li><b>Delete:</b> Topset › You › Account › Delete account removes your account and all your training from the server for good.</li>
<li><b>Apple Health:</b> stop sharing any time in the Health app or in iPhone Settings.</li>
</ul>

<h2>Questions</h2>
<p>Write to us from Topset › You › Send feedback.</p>`;

/** The whole policy page. */
export function privacyPage(): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Privacy · Topset</title><style>${STYLE}</style></head><body><main>${BODY}</main></body></html>`;
}

export function privacyRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/privacy", (c) => c.html(privacyPage()));
  return app;
}
