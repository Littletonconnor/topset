// The page an AI app's sign-in lands on: sign in to Topset by email, then
// choose what the AI may do. Plain HTML and a little script, no build step.
// It talks to Supabase Auth for sign-in and to this API for the rest. Only
// the directory reviewers' account signs in with a password (reviewEmail.ts).

import { REVIEW_EMAIL } from "../services/reviewEmail.ts";
import type { BrandMark } from "./brandMarks.ts";
import { brandMarks } from "./brandMarks.ts";

export interface ConsentPageConfig {
  /** https://<ref>.supabase.co/auth/v1 */
  readonly issuer: string;
  readonly publishableKey: string;
}

/** Optional grants, in the order the page lists them. training:read is always granted. Health starts unticked. */
const CHOICES = [
  ["health:read", "Read your Apple Health data", "Sleep, resting heart rate and HRV. Off unless you tick it."],
  ["program:propose", "Draft programs and changes", "You accept or reject every draft in the app."],
  ["log:write", "Log workouts you describe", "Each one shows who logged it, and you can undo it."],
  ["notes:write", "Save check-ins and notes", "Weekly check-ins and block reviews, kept in Topset."],
  [
    "home:write",
    "Post findings to your Home",
    "Short findings in one card you place. You can pin, dismiss or silence any.",
  ],
] as const;

const STYLE = `
:root{color-scheme:dark light;--bg:#000;--card:#141414;--ink:#fff;--ink2:rgba(235,235,245,.62);--line:rgba(255,255,255,.1);--accent:#0071E3;--on:#FFFFFF;--alert:#FF453A}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--card:#fff;--ink:#000;--ink2:rgba(60,60,67,.78);--line:rgba(0,0,0,.08);--alert:#D70015}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.4 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif}
main{max-width:420px;margin:0 auto;padding:48px 20px}h1{font-size:28px;line-height:1.15;margin:0 0 8px}p{margin:0 0 16px;color:var(--ink2)}
.card{background:var(--card);border-radius:16px;padding:4px 16px;margin:20px 0}label.row{display:flex;gap:12px;align-items:flex-start;padding:14px 0;border-top:1px solid var(--line)}
label.row:first-child{border-top:0}.row b{display:block;font-weight:600}.row small{color:var(--ink2);font-size:15px}input[type=checkbox]{flex:none;width:22px;height:22px;margin:2px 0 0;accent-color:var(--accent)}
input[type=email],input[inputmode=numeric]{width:100%;font:inherit;padding:14px 16px;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);margin:0 0 12px}
button{width:100%;min-height:50px;font:inherit;font-weight:600;border:0;border-radius:14px;cursor:pointer;margin:0 0 10px}
.go{background:var(--accent);color:var(--on)}.quiet{background:transparent;color:var(--ink2)}.err{color:var(--alert)}[hidden]{display:none!important}
.marks{display:flex;align-items:center;gap:10px;margin:0 0 24px}.mark{width:56px;height:56px;border-radius:13px;display:flex;align-items:center;justify-content:center;flex:none}
.mark svg{width:100%;height:100%}.dots{display:flex;gap:4px}.dots i{width:4px;height:4px;border-radius:2px;background:var(--ink2);opacity:.5}`;

/** One mark as a tile, from Topset's own constants, never request data. */
function markHtml(mark: BrandMark): string {
  return `<span class="mark" style="background:${mark.tile};box-shadow:inset 0 0 0 1px ${mark.edge}">${mark.inner}</span>`;
}

const STACK = markHtml(brandMarks.stack);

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

const BODY = `<main>
<section id="signin" hidden><div class="marks">${STACK}</div><h1>Sign in to Topset</h1><p>Use the email you use in the Topset app.</p>
<form id="email-form"><input type="email" id="email" autocomplete="email" placeholder="you@example.com" required><button class="go">Email me a code</button></form>
<form id="code-form" hidden><p id="sent"></p><input inputmode="numeric" id="code" autocomplete="one-time-code" maxlength="6" placeholder="6-digit code"><button class="go">Sign in</button></form>
<form id="password-form" hidden><input type="password" id="password" autocomplete="current-password" placeholder="Password" required><button class="go">Sign in</button></form></section>
<section id="consent" hidden><div class="marks"><span id="ai-mark" hidden></span><span class="dots" id="ai-dots" hidden><i></i><i></i><i></i></span>${STACK}</div><h1 id="title"></h1><p id="who"></p><p class="err" id="unverified" hidden></p>
<div class="card"><label class="row"><input type="checkbox" checked disabled><span><b>Read your training</b><small>Workouts, programs, lifts, body weight and settings. Always on: tools need it.</small></span></label>${choicesHtml()}</div>
<p id="third"></p><p>You can change this or disconnect any time in Topset under You › AI connections.</p>
<button class="go" id="allow">Connect</button><button class="quiet" id="deny">Don't connect</button></section>
<section id="setup" hidden><h1>Set up Topset first</h1><p>Open Topset on your iPhone and sign in with the same email, then connect your AI again.</p></section>
<p class="err" id="error" role="alert"></p></main>`;

/** The browser side: sign in, read the request, send the decision. Kept small and dependency-free. */
function script(config: ConsentPageConfig): string {
  return `const C=${JSON.stringify(config).replaceAll("<", String.raw`\u003C`)};const M=${JSON.stringify(AI_MARKS).replaceAll("<", String.raw`\u003C`)};const R=${JSON.stringify(REVIEW_EMAIL)};const $=(id)=>document.getElementById(id);
const id=new URLSearchParams(location.search).get("authorization_id");
const fail=(text)=>{$("error").textContent=text;};
const show=(name)=>{for(const s of ["signin","consent","setup"])$(s).hidden=s!==name;};
const auth=(path,body)=>fetch(C.issuer+path,{method:"POST",headers:{apikey:C.publishableKey,"content-type":"application/json"},body:JSON.stringify(body)});
const api=(path,init={})=>fetch(path,{...init,headers:{authorization:"Bearer "+sessionStorage.getItem("topset_token"),"content-type":"application/json"}});
function takeLinkToken(){const h=new URLSearchParams(location.hash.slice(1));if(h.get("access_token")){sessionStorage.setItem("topset_token",h.get("access_token"));history.replaceState(null,"",location.pathname+location.search);}}
async function load(){
  if(!id){fail("This page opens from your AI app's Connect button.");return;}
  if(!sessionStorage.getItem("topset_token")){show("signin");return;}
  const r=await api("/oauth/consent/"+encodeURIComponent(id));
  if(r.status===401){sessionStorage.removeItem("topset_token");show("signin");return;}
  const d=await r.json();
  if(!r.ok){fail(d.error?.message??"That didn't go through. Start again from your AI app.");return;}
  if(d.redirect_url){location.assign(d.redirect_url);return;}
  if(d.needs_profile){show("setup");return;}
  $("title").textContent="Connect "+d.client_name+" to Topset";
  const mark=$("ai-mark");if(mark&&d.client_verified&&Object.hasOwn(M,d.client_name)){mark.outerHTML=M[d.client_name];$("ai-dots").hidden=false;}
  $("who").textContent=d.client_name+" will see your training"+(d.email?" as "+d.email:"")+". Choose what else it may do.";
  $("third").textContent=d.client_name+" is a separate company. What you allow here is sent to it, and its own privacy policy covers what it does with it.";
  if(!d.client_verified){$("unverified").hidden=false;$("unverified").textContent="Topset couldn't confirm which app this is: \u201C"+d.client_name+"\u201D is the name it gave itself. Connect only if you just started this from an app you trust.";}
  show("consent");
}
async function decide(approve){
  const scopes=approve?["training:read",...[...document.querySelectorAll("input[name=scope]:checked")].map((b)=>b.value)]:[];
  const r=await api("/oauth/consent",{method:"POST",body:JSON.stringify({authorization_id:id,approve,scopes})});
  const d=await r.json();
  if(r.ok){location.assign(d.redirect_url);}else{fail(d.error?.message??"That didn't go through. Start again from your AI app.");}
}
$("email-form").onsubmit=async(e)=>{e.preventDefault();const email=$("email").value.trim();
  if(email.toLowerCase()===R){fail("");$("email-form").hidden=true;$("password-form").hidden=false;$("password").focus();return;}
  const r=await fetch(C.issuer+"/otp?redirect_to="+encodeURIComponent(location.href),{method:"POST",headers:{apikey:C.publishableKey,"content-type":"application/json"},body:JSON.stringify({email,create_user:true})});
  if(!r.ok){fail("Couldn't send the email. Wait a minute and try again.");return;}
  fail("");$("sent").textContent="We emailed "+email+". Enter the code, or open the link in that email on this device.";$("email-form").hidden=true;$("code-form").hidden=false;};
$("code-form").onsubmit=async(e)=>{e.preventDefault();
  const r=await auth("/verify",{type:"email",email:$("email").value.trim(),token:$("code").value.trim()});
  const d=await r.json();if(!r.ok||!d.access_token){fail("That code didn't work. Check the newest email.");return;}
  sessionStorage.setItem("topset_token",d.access_token);fail("");load();};
$("password-form").onsubmit=async(e)=>{e.preventDefault();
  const r=await auth("/token?grant_type=password",{email:$("email").value.trim(),password:$("password").value});
  const d=await r.json();if(!r.ok||!d.access_token){fail("That password didn't work.");return;}
  sessionStorage.setItem("topset_token",d.access_token);fail("");load();};
$("allow").onclick=()=>decide(true);$("deny").onclick=()=>decide(false);
takeLinkToken();load();`;
}

/** The whole page. The config is JSON-encoded into the script with "<" escaped, so no value can close the tag. */
export function consentPage(config: ConsentPageConfig): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Connect your AI · Topset</title><meta name="referrer" content="no-referrer"><style>${STYLE}</style></head>
<body>${BODY}<script>${script(config)}</script></body></html>`;
}
