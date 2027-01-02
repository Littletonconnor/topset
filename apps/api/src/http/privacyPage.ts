// The privacy policy at /privacy: what Topset keeps, where, who else handles
// it, how long, and how a lifter takes it out or deletes it. The App Store,
// TestFlight, Welcome and You › About all link here. Plain HTML, no script.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { CONTACT_EMAIL, staticPage } from "./staticPage.ts";

/** The date this text last changed. Update it with every change to the text. */
const UPDATED = "2 January 2027";

const MAIL = `<a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a>`;

const BODY = `<h1>Privacy</h1><p>Updated ${UPDATED}</p>
<p>Topset is a strength-training log. It keeps your training so you can see your progress and, if you choose, let your own AI read it. Topset never sells your data, shows ads, tracks you across other apps or websites, or uses your training to build AI models.</p>
<p>In this policy, "Topset", "we" and "us" mean the developer named as the seller on Topset's App Store page.</p>

<h2>Without an account</h2>
<p>You can use Topset without signing in. Then everything you log stays on your iPhone, and only crash, error and usage reports (below) leave it, marked with a random number for that install. Signing in later syncs what you logged so far.</p>

<h2>On the website</h2>
<p>Leave your email on gettopset.app and Topset keeps it, with the date and the social network whose link brought you, to send you one email the day the app is out. It is used for nothing else, and deleted once that email is sent. To be taken off sooner, write to ${MAIL}. The website sets no cookies and has no analytics or tracking.</p>

<h2>What Topset keeps</h2>
<ul>
<li><b>Your account:</b> the email address you sign in with, or the private relay address Sign in with Apple gives Topset, your name if you give one, and an account number Topset makes for you.</li>
<li><b>Your training:</b> workouts, sets, cardio with its distance, time and heart rate, programs, notes, goals, limits and injuries you enter, settings, gyms, the exercises you add, the routes of runs, walks and rides you track, and your answers to what Topset asks you.</li>
<li><b>Your body:</b> body weight and measurements you log.</li>
<li><b>Apple Health readings, only if you allow them:</b> sleep, resting heart rate, heart rate variability, body weight, waist, body fat, and the cardio other apps and your watch recorded, with its distance, time and heart rate. Topset also saves your finished workouts, body weight and measurements to Health.</li>
<li><b>Your AI connections:</b> which AI apps you connected, when, and what each may do, plus the programs, notes and recaps they send to Topset.</li>
<li><b>Your subscription, if you have one:</b> the plan, when it renews or ends, and Apple's number for it, all from Apple. Topset never sees your card or your Apple Account.</li>
<li><b>Feedback you send</b> from the app, with the app version and iPhone model.</li>
<li><b>Crash, error and usage reports:</b> what went wrong in the app or on the server, how long things took, which screens and features were used, the app version and iPhone model. Once you sign in they carry the account number Topset made for you, so we can find what went wrong when you write to us. They never include your email, your name, your training or your Health readings.</li>
</ul>
<p>Friends you add see your workouts, with the weight and reps of your sets. The weights always come with the lifts. They also see how far and how long your cardio went, and your fastest mile and longest walk or run, cardio from Apple Health included. They never see your heart rate, sleep, body weight or measurements. In What friends see you can turn off your lifts, the days you trained with the cardio in them, and your photo, and you can remove a friend at any time.</p>
<p>Your friends' friends can find you in a friend's list of friends, by name and photo, and ask to add you. They see your training only once you say yes. The app tells you before anyone can find you this way, and you can turn Friends of friends off in What friends see.</p>
<p>Everyone on Topset can find you in Find people by your first name and last initial, such as Sam R., and ask to add you. It shows no photo and nothing about your training. The app tells you before you are listed, and you can turn Find people off in What friends see. Anyone there can hide or report a name.</p>
<p>A program you send to a friend opens for anyone who has its link. It shows the program and your first name, never your weights, notes or workouts. Stop training it together and the link stops working.</p>
<p>A workout or PR you send as a link opens for anyone who has it. It shows your first name and what you chose to send: the lifts, and their weights unless you turned Show weights off. Delete the workout and the link stops working.</p>
<p>Get Topset on a link's page copies the link to your clipboard. Topset reads the clipboard only when you tap Paste on its first screen.</p>
<p>Your profile photo is optional. A small copy is kept in your account, so it is there when you sign in again. Friends, and your friends' friends while Friends of friends is on, see it only while Profile photo is on in What friends see. Someone you ask to add sees it too. Remove the photo and the copy is deleted. It isn't in an export, and no AI can see it.</p>
<p>Your steps from Apple Health stay on your iPhone: they draw the charts on Cardio and never sync.</p>
<p>The route of a run, walk or ride is kept in your account, so its map is there when you sign in again. It isn't in an export, and neither your friends nor an AI can see it. Allow it in Apple Health and Topset also shows the routes your watch or other apps recorded.</p>

<h2>How Topset uses it</h2>
<ul>
<li>To run the app: save and sync your training, work out your next weights, records and weekly sets, and show your progress.</li>
<li>To give your connected AI what you allowed it to read.</li>
<li>To answer your feedback, and find and fix what breaks or runs slowly.</li>
<li>To count how many people use Topset and which parts they use.</li>
</ul>
<p>Nothing else. Topset has no advertising, no tracking across other apps or websites, and no data brokers.</p>

<h2>Apple Health</h2>
<p>Health readings are used only to show your recovery and training in Topset and, if you allow it, to share with an AI you connect. The one other place they go: friends you add see the distance and time of cardio from Apple Health, unless you turn off Days trained in What friends see. They are never used for advertising or marketing, never sold and never stored in iCloud by Topset. You can stop sharing any time in the Health app or in iPhone Settings.</p>

<h2>Where it lives</h2>
<p>Everything you log is saved on your iPhone first, so the app works offline. Once you sign in, it syncs to Topset's server, hosted by Railway, and its database, hosted by Supabase, both in the United States. If you live elsewhere, your data is transferred to the United States to provide the service. It's encrypted in transit, and the database is encrypted at rest. Your sign-in stays in your iPhone's Keychain. If you add a passkey, Topset keeps only its public half: your face, fingerprint and the passkey itself never leave your devices.</p>

<h2>Who else handles it</h2>
<ul>
<li><b>Supabase</b> stores the database and handles sign-in.</li>
<li><b>Railway</b> runs Topset's server.</li>
<li><b>Resend</b> sends the sign-in code emails.</li>
<li><b>Cloudflare</b> checks that a person, not a program, is asking for a sign-in code. It looks at your connection and device to decide, and never sees your training.</li>
<li><b>Sentry</b> receives crash, error and usage reports, with your account number once you sign in.</li>
<li><b>Apple</b> provides Sign in with Apple, Apple Health, the App Store and TestFlight, and takes any payment. When you subscribe, Topset gives Apple your account number so the subscription finds you.</li>
</ul>
<p>Each handles your data only to provide its part of Topset, under its contract with us. We share data with others only if the law requires it.</p>

<h2>Your AI</h2>
<p>Topset doesn't run an AI of its own. If you connect an AI app such as Claude (by Anthropic), ChatGPT (by OpenAI) or Gemini (by Google), Topset sends that app your training: workouts, programs, lifts, goals, limits, body weight and measurements, and settings. Nothing goes to an AI until you connect it yourself. The connect page names the app, says what it will see, and asks before anything more is shared. Apple Health readings (sleep, resting heart rate and HRV) are sent only if you tick that box, which starts unticked. That app is a separate company, and its own privacy policy covers what it does with your data. You can change what an AI may see, or disconnect it, any time in Topset › You › AI connections.</p>

<h2>How long it's kept</h2>
<ul>
<li>Your account and training: until you delete them.</li>
<li>Deleted accounts: removed from the database right away; copies in its backups expire within 30 days.</li>
<li>Crash, error and usage reports: up to 90 days, also after you delete your account.</li>
<li>Topset's own server logs record which page was asked for and how long it took, never your IP address or training, and are kept up to 30 days.</li>
</ul>

<h2>Your choices and rights</h2>
<ul>
<li><b>See and take out:</b> download all your training as a file from Topset › You › Your data › Export.</li>
<li><b>Correct:</b> change or delete any workout, set, program or setting in the app.</li>
<li><b>Delete:</b> Topset › You › Account › Delete account removes your account and all your training from the server for good, and ends Sign in with Apple's link to Topset.</li>
<li><b>Your AI:</b> disconnect any AI in Topset › You › AI connections.</li>
</ul>
<p>Wherever you live, you can ask us what we hold about you, to correct or delete it, or to stop using it, by writing to ${MAIL}. We answer within 30 days. If you're in the European Union or the United Kingdom, you may also complain to your data protection authority. Topset doesn't sell or share personal information for advertising, as California law defines it.</p>

<h2>Children</h2>
<p>Topset is not meant for children under 13 and doesn't knowingly keep their data. If you think a child under 13 has given Topset data, write to ${MAIL} and we'll delete it.</p>

<h2>Changes</h2>
<p>When this policy changes, the date at the top changes, and the app tells you about anything important before it applies.</p>

<h2>Questions</h2>
<p>Write to ${MAIL}, or from Topset › You › Send feedback.</p>`;

/** The whole policy page. */
export function privacyPage(): string {
  return staticPage("Privacy", BODY);
}

export function privacyRoutes() {
  const app = new Hono<HttpEnv>();
  app.get("/privacy", (c) => c.html(privacyPage()));
  return app;
}
