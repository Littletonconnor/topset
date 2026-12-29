// Help at /support: how to reach Topset and the answers people ask for most.
// The App Store's support link and You › Guide › Help open it. Plain HTML,
// no script.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { CONTACT_EMAIL, fold, staticPage } from "./staticPage.ts";

const QUESTIONS = [
  [
    "Do I need an AI to use Topset?",
    "No. Topset logs your workouts, works out each lift's next weight from your own sets, and shows your records and progress on its own. Connecting an AI only adds to that.",
  ],
  [
    "How do I connect my AI?",
    "In Topset, open You › AI connections, pick your app and follow its steps. The <a href='/ai'>AI guide</a> has them too, with what your AI can see and what to ask it.",
  ],
  [
    "What can my AI see and change?",
    "It reads the training you allowed when you connected it. It can propose programs and changes. Programs always wait in Topset until you accept them; one-off changes to a day do too, unless you turn on Accept small tweaks automatically. You can undo any change. Disconnect it any time in You › AI connections.",
  ],
  [
    "Does Topset need a signal at the gym?",
    "No. Every set saves on your iPhone first and syncs once you're back online.",
  ],
  [
    "How do I add friends and challenge them?",
    "On Today, open Friends, tap + and send your invite link. A friend new to Topset taps Get Topset on your link, then Paste on Topset's first screen. Once they join, you see each other's workouts and a leaderboard of records. Tap + › New challenge to start one with a friend or several, such as the fastest mile or first to 100 push-ups. To add someone a friend knows, open that friend and tap how many friends they have. To choose what you share, tap + › Add friends › What friends see.",
  ],
  ["How do I change the weight unit?", "You › My gym."],
  [
    "How do I bring my history from another app?",
    "Open You › Your data › Import history and tap the app you use now: it shows where the export is. Share it to Topset, and your workouts are in History next time you open Topset. For any other app, choose Another app and pick screenshots of your last workouts.",
  ],
  ["How do I take my data out?", "You › Your data › Export saves everything as a CSV or JSON file."],
  [
    "How do I delete my account?",
    "You › Account › Delete account removes your account and all your training from Topset's server for good.",
  ],
] as const;

const ANSWERS = QUESTIONS.map(([question, answer]) => fold(question, `<p>${answer}</p>`)).join("");

const BODY = `<h1>Help</h1>
<p>Tap a question, or write to <a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a>. In the app, You › Send feedback reaches the same place. Every message is read.</p>
<div class="card">${ANSWERS}</div>`;

/** The whole help page. */
export function supportPage(): string {
  return staticPage("Help", BODY);
}

export function supportRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/support", (c) => c.html(supportPage()));
  return app;
}
