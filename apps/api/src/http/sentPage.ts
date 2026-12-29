// The page behind something a lifter sent: a friend link, a program or a
// workout. The picture its reader tapped, what it is, and one button at the
// bottom that gets Topset. An iPhone hands nothing from a link to an app
// installed after it, so Get Topset copies the link, and Topset's first screen
// offers to paste it. On a computer the button is a code for an iPhone's camera.
import type { Context } from "hono";
import { APP_ORIGIN } from "../services/openLink.ts";
import type { HttpEnv } from "./context.ts";
import { scriptedPage } from "./pageSecurity.ts";
import { escaped, page, STACK } from "./pageStyle.ts";
import { qrSvg } from "./qrCode.ts";

/**
 * Topset's Apple ID, from App Store Connect › App Information. It is Topset's from the day the app was registered;
 * Safari shows its own Open or View bar for it once the app is on the App Store, and nothing before.
 */
const APP_STORE_ID = "6846258646";

const STYLE = `main{max-width:420px;min-height:100vh;min-height:100dvh;margin:0 auto;padding:0 20px;display:flex;flex-direction:column}
.top{display:block;width:calc(100% + 40px);height:auto;aspect-ratio:1200/630;object-fit:cover;margin:0 -20px 24px}
h1{font-size:32px;letter-spacing:-.025em;margin:0 0 6px}.say p{margin:0}.brand,.scan{display:none}
.more{padding:20px 0 28px}h2{font-size:20px;letter-spacing:-.02em;margin:22px 0 10px}h2:first-child{margin-top:2px}
.card{background:var(--card);border-radius:24px;padding:2px 18px}
ul{list-style:none;margin:0;padding:0}li{display:flex;align-items:center;gap:8px;padding:12px 0;font-weight:600}li+li{border-top:1px solid var(--line)}
li i{font-size:12px;font-weight:700;font-style:normal;line-height:20px;color:#6B4A00;background:#FFE9A8;border-radius:5px;padding:0 6px}
.more img{display:block;width:100%;height:auto}.from{display:flex;align-items:center;gap:14px;padding:14px 16px;margin-top:20px}.from p{font-size:15px;line-height:20px;margin:0}.from .mark{width:44px;height:44px;border-radius:10px}
li span{margin-left:auto;color:var(--ink2);font-weight:400;white-space:nowrap}
.dock{position:sticky;bottom:0;margin:auto -20px 0;padding:14px 20px calc(14px + env(safe-area-inset-bottom));background:var(--bg);text-align:center}
.dock:before{content:"";position:absolute;left:0;right:0;bottom:100%;height:28px;background:linear-gradient(transparent,var(--bg));pointer-events:none}
.dock p{font-size:15px;margin:10px 0 0}
@media (min-width:900px) and (pointer:fine){main{max-width:1000px;min-height:100vh;padding:72px 32px;display:grid;grid-template-columns:minmax(0,1.5fr) minmax(0,1fr);column-gap:56px;align-content:center;align-items:center}
.top{width:100%;margin:0;border-radius:24px}h1{font-size:40px}.brand{display:flex;align-items:center;gap:10px;margin:0 0 20px;font-size:20px}.brand .mark{width:32px;height:32px;border-radius:8px}
.say{grid-column:2;grid-row:1}.more{grid-column:1;grid-row:2;padding:24px 0 0}.dock,.more img{display:none}
.scan{display:flex;align-items:center;gap:16px;margin-top:24px}.scan svg{display:block;width:136px;height:136px;padding:12px;background:#fff;border-radius:18px;flex:none}}`;

/**
 * Get Topset: copies the link, then follows the button's own address. The copy happens inside the tap, the only
 * moment Safari allows it, and a phone that won't copy still goes on to install.
 */
const COPY_INVITE = `document.querySelector("[data-invite]").addEventListener("click",(event)=>{const link=event.currentTarget;const field=document.createElement("textarea");field.value=link.dataset.invite;field.readOnly=true;field.style="position:fixed;top:0;opacity:0;font-size:16px";document.body.append(field);field.select();field.setSelectionRange(0,field.value.length);const copied=document.execCommand("copy");field.remove();if(!copied&&navigator.clipboard){event.preventDefault();const go=()=>{location.href=link.href};navigator.clipboard.writeText(link.dataset.invite).then(go,go)}});`;

export interface SentPage {
  /** What Messages calls the link, already escaped. */
  readonly title: string;
  /** The page's own heading, when it isn't the title; already escaped. */
  readonly heading?: string;
  /** What Messages says under the title, already escaped; may be empty. */
  readonly description: string;
  /** The line under the heading, when it isn't the description; already escaped. */
  readonly line?: string;
  /** The picture Messages shows, as a path here. */
  readonly image: string;
  /** The link itself, https://mcp.gettopset.app/f/<code>. */
  readonly link: string;
  /** The topset:// link the app opens it with. */
  readonly opens: string;
  /** Who sent it, by their first name, not escaped. */
  readonly sender: string;
  /** What is under the line, as HTML from this server. */
  readonly more: string;
}

/** What Messages shows for a link: its title, a line and a picture. */
function previewTags({ title, description, image, link }: SentPage): string {
  return [
    `<meta property="og:title" content="${title}">`,
    `<meta property="og:site_name" content="Topset">`,
    `<meta property="og:description" content="${description}">`,
    `<meta property="og:image" content="${APP_ORIGIN}${image}">`,
    `<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">`,
    `<meta name="twitter:card" content="summary_large_image">`,
    `<meta name="apple-itunes-app" content="app-id=${APP_STORE_ID}, app-argument=${link}">`,
  ].join("");
}

/** Get Topset and Open it; while there is nowhere to send people for Topset, opening it comes first. */
function dock({ link, opens, sender }: SentPage, installUrl: string | undefined): string {
  return installUrl === undefined
    ? `<a class="go" href="${opens}">Open in Topset</a><p>New to Topset? Ask ${escaped(sender)} for it.</p>`
    : `<a class="go" href="${escaped(installUrl)}" data-invite="${link}">Get Topset</a><p>Already have Topset? <a href="${opens}">Open it</a></p>`;
}

/** The whole page, and what its browser may run. */
export function sentPage(sent: SentPage, installUrl: string | undefined): { html: string; policy: string } {
  const { title, heading = title, description, line = description, image, link, more } = sent;
  const say = `<div class="say"><div class="brand">${STACK}<b>Topset</b></div><h1>${heading}</h1>${line === "" ? "" : `<p>${line}</p>`}<div class="scan">${qrSvg(link)}<b>Scan with<br>your iPhone</b></div></div>`;
  const script = installUrl === undefined ? "" : `<script>${COPY_INVITE}</script>`;
  const body = `<main><img class="top" src="${image}" width="1200" height="630" alt="">${say}<div class="more">${more}</div><div class="dock">${dock(sent, installUrl)}</div></main>${script}`;
  return {
    html: page({ title, style: STYLE, head: previewTags(sent), body }),
    policy: scriptedPage(COPY_INVITE),
  };
}

/** Answers with the page. */
export function sendPage(c: Context<HttpEnv>, sent: SentPage, installUrl: string | undefined) {
  const { html, policy } = sentPage(sent, installUrl);
  c.header("Content-Security-Policy", policy);
  return c.html(html);
}
