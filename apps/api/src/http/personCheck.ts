// The check that a person, not a program, is asking for a sign-in code:
// Cloudflare Turnstile, only when Supabase asks for it. It runs by itself and shows a box to tick only when
// Cloudflare wants one. The connect page runs it beside its own sign-in; the
// iPhone app opens /sign-in/check in a small web view and is handed the answer.
// Supabase Auth is what checks the answer, with the secret half of the key.
import { Hono } from "hono";
import type { HttpEnv } from "./context.ts";
import { scriptedPage } from "./pageSecurity.ts";

/** Where Turnstile's script and the frame it runs in come from. */
export const TURNSTILE = "https://challenges.cloudflare.com";

/** Loads Turnstile's script, which calls `checkReady` when it can be used. Goes after PERSON_CHECK. */
export const TURNSTILE_TAG = `<script src="${TURNSTILE}/turnstile/v0/api.js?render=explicit&onload=checkReady" async></script>`;

/**
 * `person(onAsk)` answers with a token Supabase takes once, or throws. Each call is a fresh check, drawn in
 * #check; `onAsk` is called when it needs a tap, and until then it gives up after 15 seconds.
 */
export const personCheckScript = (siteKey: string): string =>
  `const loaded=new Promise((go)=>{window.checkReady=go;});let drawn;
const person=(onAsk)=>new Promise((done,stop)=>{const no=()=>{stop(new Error("not checked"));return true;};const late=setTimeout(no,15000);
loaded.then(()=>{if(drawn!==undefined)turnstile.remove(drawn);
drawn=turnstile.render("#check",{sitekey:${JSON.stringify(siteKey)},action:"sign-in",appearance:"interaction-only",size:"flexible",retry:"never","refresh-expired":"never","response-field":false,
callback:(token)=>{clearTimeout(late);done(token);},"error-callback":no,"timeout-callback":no,"before-interactive-callback":()=>{clearTimeout(late);onAsk?.();}});}).catch(no);});`;

/** Tells the app what happened, through the message handler its web view adds. In a browser nobody listens. */
const TELL_APP = `const tell=(message)=>window.webkit?.messageHandlers?.personCheck?.postMessage(message);
person(()=>tell({state:"asking"})).then((token)=>tell({state:"passed",token}),()=>tell({state:"failed"}));`;

/** The page the app's web view opens: the check and nothing else, on the app's own background. */
function checkPage(siteKey: string): { readonly html: string; readonly policy: string } {
  const code = `${personCheckScript(siteKey)}\n${TELL_APP}`;
  const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>Topset</title><style>:root{color-scheme:light dark}body{margin:0;background:transparent}</style></head><body><div id="check"></div><script>${code}</script>${TURNSTILE_TAG}</body></html>`;
  return { html, policy: scriptedPage(code, { frames: TURNSTILE }) };
}

/** GET /sign-in/check, or a 404 until the check has a key. */
export function personCheckRoutes(siteKey: string | undefined) {
  const app = new Hono<HttpEnv>();
  if (siteKey === undefined) {
    return app;
  }
  const page = checkPage(siteKey);
  return app.get("/sign-in/check", (c) => {
    c.header("Cache-Control", "no-store");
    c.header("Content-Security-Policy", page.policy);
    return c.html(page.html);
  });
}
