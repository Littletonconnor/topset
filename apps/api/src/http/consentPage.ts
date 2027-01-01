// The page an AI app's sign-in lands on: sign in to Topset by email, then
// choose what the AI may do. Plain HTML and a little script, no build step.
// It talks to Supabase Auth for sign-in and to this API for the rest. Only
// the directory reviewers' account signs in with a password (reviewEmail.ts).

import { REVIEW_EMAIL } from "../services/reviewEmail.ts";
import { brandMarks } from "./brandMarks.ts";
import { scriptedPage } from "./pageSecurity.ts";
import { personCheckScript, TURNSTILE, TURNSTILE_TAG } from "./personCheck.ts";
import { markHtml, page, STACK } from "./pageStyle.ts";

export interface ConsentPageConfig {
  /** https://<ref>.supabase.co/auth/v1 */
  readonly issuer: string;
  readonly publishableKey: string;
  /** Whether Supabase can sign a browser in with Apple: it needs a Services ID and its secret. */
  readonly appleSignIn: boolean;
  /** Turnstile's public key. Set, signing in by email can check that a person is asking. */
  readonly turnstileSiteKey?: string;
}

/** Optional grants, in the order the page lists them. training:read is always granted. Health starts unticked. */
const CHOICES = [
  ["health:read", "Read your Apple Health data", "Sleep, resting heart rate and HRV. Off unless you tick it."],
  ["program:propose", "Draft programs and changes", "Programs always wait for you to accept in the app."],
  ["log:write", "Log workouts you describe", "Each one shows who logged it, and you can undo it."],
  ["notes:write", "Save recaps and notes", "How your weeks and programs went, kept in Topset."],
] as const;

const STYLE = `main{max-width:440px;margin:0 auto;padding:48px 20px 24px}h1{font-size:28px}
.marks{display:flex;align-items:center;gap:10px;margin:0 0 24px}.dots{display:flex;gap:4px}.dots i{width:4px;height:4px;border-radius:2px;background:var(--ink2);opacity:.5}
.card{background:var(--card);border-radius:24px;padding:4px 20px;margin:20px 0}.row{display:flex;gap:14px;align-items:flex-start;padding:14px 0;cursor:pointer}.row+.row{border-top:1px solid var(--line)}
.row b{display:block}.row small{display:block;color:var(--ink2);font-size:15px;line-height:1.35}input[type=checkbox]{flex:none;width:22px;height:22px;margin:2px 0 0;accent-color:var(--accent)}
.field{display:block;font-size:15px;font-weight:600;margin:0 0 6px}.field input{display:block;width:100%;min-height:50px;font:inherit;font-size:17px;font-weight:400;padding:12px 16px;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);margin:6px 0 16px}
#code{font-size:22px;letter-spacing:.2em;font-variant-numeric:tabular-nums}
.fine{font-size:15px}.err{color:var(--alert)}.err:empty{display:none}
.apple{display:flex;align-items:center;justify-content:center;gap:8px;background:var(--ink);color:var(--bg);margin:0 0 24px}.apple svg{width:18px;height:18px;margin-top:-3px}`;

/** The recognised apps' tiles, by the name the consent service gives a verified client. */
const AI_MARKS = Object.fromEntries(
  Object.entries(brandMarks.byClientName).map(([name, mark]) => [name, markHtml(mark)]),
);

function choicesHtml(): string {
  return CHOICES.map(
    ([scope, title, detail]) =>
      `<label class="row"><input type="checkbox" name="scope" value="${scope}"${scope === "health:read" ? "" : " checked"}><span><b>${title}</b><small>${detail}</small></span></label>`,
  ).join("");
}

/** For a lifter who made their account with Apple, and may have hidden the email it uses. */
const APPLE_BUTTON = `<button type="button" class="go apple" id="apple"><svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701"/></svg>Continue with Apple</button>`;

const signInHtml = (
  apple: boolean,
): string => `<section id="signin" hidden><div class="marks">${STACK}</div><h1 id="signin-title">Sign in to Topset</h1>
<p>Sign in the same way you do in the Topset app.</p>${apple ? APPLE_BUTTON : ""}
<form id="email-form"><label class="field">Email<input type="email" id="email" autocomplete="email" placeholder="you@example.com" required></label><button class="go">Email me a code</button></form>
<form id="code-form" hidden><p id="sent"></p><label class="field">Code<input inputmode="numeric" id="code" autocomplete="one-time-code" maxlength="8" required></label><button class="go">Sign in</button><button type="button" class="quiet" id="resend">Send a new code</button><button type="button" class="quiet" id="change-email">Use another email</button></form>
<form id="password-form" hidden><label class="field">Password<input type="password" id="password" autocomplete="current-password" required></label><button class="go">Sign in</button></form><div id="check"></div></section>`;

const CONSENT = `<section id="consent" hidden><div class="marks"><span id="ai-mark" hidden></span><span class="dots" id="ai-dots" hidden><i></i><i></i><i></i></span>${STACK}</div><h1 id="title"></h1><p id="who"></p><p class="err" id="unverified" hidden></p>
<div class="card"><label class="row"><input type="checkbox" checked disabled><span><b>Read your training</b><small>Workouts, programs, lifts, body weight and settings. Always on: tools need it.</small></span></label>${choicesHtml()}</div>
<p class="fine" id="third"></p><p class="fine">You can change this or disconnect any time in Topset under You › AI connections.</p>
<button class="go" id="allow">Connect</button><button class="quiet" id="deny">Don't connect</button></section>`;

const bodyHtml = (apple: boolean): string => `<main>${signInHtml(apple)}${CONSENT}
<section id="setup" hidden><div class="marks">${STACK}</div><h1>No training here yet</h1><p id="no-profile"></p><p>In Topset on your iPhone, You › Account shows how you signed in and your email. Use the same here. New to Topset? Sign in on your iPhone first.</p><button class="go" id="switch">Sign in another way</button></section>
<p class="err" id="error" role="alert"></p></main>`;

/**
 * Sign in with Apple, in the browser. Apple's answer comes back as a code only this tab can spend, since the tab
 * holds the other half: the page never reads a sign-in from its address.
 */
const APPLE_SCRIPT = String.raw`async function takeAppleCode(){const q=new URLSearchParams(location.search);const code=q.get("code");const half=sessionStorage.getItem("topset_half");
  if(!code&&!q.get("error"))return;
  sessionStorage.removeItem("topset_half");history.replaceState(null,"",location.pathname+"?authorization_id="+encodeURIComponent(id??""));
  const r=code&&half?await auth("/token?grant_type=pkce",{auth_code:code,code_verifier:half}):null;const d=r?.ok?await r.json():{};
  if(d.access_token)sessionStorage.setItem("topset_token",d.access_token);else fail("That sign-in didn't go through. Try again.");}
const base64url=(bytes)=>btoa(String.fromCharCode(...bytes)).replaceAll("+","-").replaceAll("/","_").replaceAll("=","");
async function withApple(){const half=base64url(crypto.getRandomValues(new Uint8Array(48)));sessionStorage.setItem("topset_half",half);
  const hash=base64url(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(half))));
  location.assign(C.issuer+"/authorize?"+new URLSearchParams({provider:"apple",redirect_to:location.href,code_challenge:hash,code_challenge_method:"s256"}));}`;
const APPLE_START = `$("apple").onclick=(e)=>busy([e.currentTarget],withApple);
takeAppleCode().catch(()=>fail("Couldn't reach Topset. Check your connection and try again.")).then(load);`;

/** Runs the check only when Supabase asks for it, and sends the same call again with the answer where Supabase looks for it. */
const GUARD = `async function guarded(path,body){const first=await auth(path,body);if(first.ok)return first;
  const why=await first.clone().json().catch(()=>null);if(why?.error_code!=="captcha_failed")return first;let token;try{token=await person();}catch{fail("The check before sign-in didn't finish. Try again.");return null;}
  return auth(path,{...body,gotrue_meta_security:{captcha_token:token}});}`;

/** The browser side: sign in, read the request, send the decision. Kept small and dependency-free. */
function script(config: ConsentPageConfig): string {
  const { turnstileSiteKey: siteKey } = config;
  return `const C=${JSON.stringify(config).replaceAll("<", String.raw`\u003C`)};const M=${JSON.stringify(AI_MARKS).replaceAll("<", String.raw`\u003C`)};const R=${JSON.stringify(REVIEW_EMAIL)};const $=(id)=>document.getElementById(id);
const id=new URLSearchParams(location.search).get("authorization_id");
const fail=(text)=>{$("error").textContent=text;};
const show=(name)=>{for(const s of ["signin","consent","setup"])$(s).hidden=s!==name;};
const auth=(path,body)=>fetch(C.issuer+path,{method:"POST",headers:{apikey:C.publishableKey,"content-type":"application/json"},body:JSON.stringify(body)});
const api=(path,init={})=>fetch(path,{...init,headers:{authorization:"Bearer "+sessionStorage.getItem("topset_token"),"content-type":"application/json"}});
${config.appleSignIn ? APPLE_SCRIPT : ""}
${siteKey === undefined ? "const guarded=auth;" : `${personCheckScript(siteKey)}\n${GUARD}`}
async function load(){
  if(!id){fail("This page opens from your AI app's Connect button.");return;}
  if(!sessionStorage.getItem("topset_token")){show("signin");return;}
  const r=await api("/oauth/consent/"+encodeURIComponent(id));
  if(r.status===401){sessionStorage.removeItem("topset_token");show("signin");return;}
  const d=await r.json();
  if(!r.ok){fail(d.error?.message??"That didn't go through. Start again from your AI app.");return;}
  if(d.redirect_url){location.assign(d.redirect_url);return;}
  if(d.needs_profile){$("no-profile").textContent=(d.email?"There's no Topset training under "+d.email:"There's no Topset training under this sign-in")+".";show("setup");return;}
  $("title").textContent="Connect "+d.client_name+" to Topset";
  const mark=$("ai-mark");if(mark&&d.client_verified&&Object.hasOwn(M,d.client_name)){mark.outerHTML=M[d.client_name];$("ai-dots").hidden=false;}
  $("who").textContent=d.client_name+" will see your training"+(d.email?" as "+d.email:"")+". Choose what else it may do.";
  $("third").textContent=d.client_name+" is a separate company. What you allow here is sent to it, and its own privacy policy covers what it does with it.";
  if(!d.client_verified){$("unverified").hidden=false;$("unverified").textContent="Topset couldn't confirm which app this is: \u201C"+d.client_name+"\u201D is the name it gave itself. Connect only if you just started this from an app you trust.";}
  show("consent");
}
const busy=async(buttons,work)=>{for(const b of buttons)b.disabled=true;try{await work();}catch{fail("Couldn't reach Topset. Check your connection and try again.");}finally{for(const b of buttons)b.disabled=false;}};
const submit=(id,work)=>{$(id).onsubmit=(e)=>{e.preventDefault();busy($(id).querySelectorAll("button"),work);};};
async function decide(approve){
  const scopes=approve?["training:read",...[...document.querySelectorAll("input[name=scope]:checked")].map((b)=>b.value)]:[];
  const r=await api("/oauth/consent",{method:"POST",body:JSON.stringify({authorization_id:id,approve,scopes})});
  const d=await r.json();
  if(r.ok){location.assign(d.redirect_url);}else{fail(d.error?.message??"That didn't go through. Start again from your AI app.");}
}
async function sendCode(){const email=$("email").value.trim();
  const r=await guarded("/otp",{email,create_user:true});if(!r)return;
  if(!r.ok){fail("Couldn't send the email. Wait a minute and try again.");return;}
  fail("");$("sent").textContent="We emailed "+email+". Enter the code from that email.";step("code-form","Check your email");$("code").value="";$("code").focus();}
const step=(name,title)=>{for(const f of ["email-form","code-form","password-form"])$(f).hidden=f!==name;$("signin-title").textContent=title;};
submit("email-form",async()=>{
  if($("email").value.trim().toLowerCase()===R){fail("");step("password-form","Sign in to Topset");$("password").focus();return;}
  await sendCode();});
$("resend").onclick=(e)=>busy([e.target],sendCode);
$("change-email").onclick=()=>{fail("");step("email-form","Sign in to Topset");$("email").focus();};
submit("code-form",async()=>{
  const r=await auth("/verify",{type:"email",email:$("email").value.trim(),token:$("code").value.trim()});
  const d=await r.json();if(!r.ok||!d.access_token){fail("That code didn't work. Check the newest email.");return;}
  sessionStorage.setItem("topset_token",d.access_token);fail("");await load();});
submit("password-form",async()=>{
  const r=await guarded("/token?grant_type=password",{email:$("email").value.trim(),password:$("password").value});if(!r)return;
  const d=await r.json();if(!r.ok||!d.access_token){fail("That password didn't work.");return;}
  sessionStorage.setItem("topset_token",d.access_token);fail("");await load();});
$("switch").onclick=()=>{sessionStorage.removeItem("topset_token");fail("");step("email-form","Sign in to Topset");show("signin");};
const choose=(approve)=>()=>busy([$("allow"),$("deny")],()=>decide(approve));
$("allow").onclick=choose(true);$("deny").onclick=choose(false);
${config.appleSignIn ? APPLE_START : "load();"}`;
}

/**
 * The whole page, and the browser policy that lets only its own script run. The config is JSON-encoded into the
 * script with "<" escaped, so no value can close the tag.
 */
export function consentPage(config: ConsentPageConfig): { readonly html: string; readonly policy: string } {
  const code = script(config);
  const checked = config.turnstileSiteKey !== undefined;
  const html = page({
    title: "Connect your AI · Topset",
    style: STYLE,
    body: `${bodyHtml(config.appleSignIn)}<script>${code}</script>${checked ? TURNSTILE_TAG : ""}`,
  });
  const reaches = new URL(config.issuer).origin;
  return { html, policy: scriptedPage(code, checked ? { reaches, frames: TURNSTILE } : { reaches }) };
}
