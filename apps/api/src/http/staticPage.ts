// The pages people read outside the app: help, the AI guide, the privacy
// policy and the terms. One column under Topset's name, with the way to the
// other pages at the foot.
import { page, STACK } from "./pageStyle.ts";

const STYLE = `.top,main,footer{max-width:680px;margin:0 auto;padding:0 20px}
.top{display:flex;align-items:center;gap:10px;padding-top:24px;font-weight:600}.top .mark{width:32px;height:32px;border-radius:8px}
main{padding-top:40px;padding-bottom:24px}main>p:first-of-type{font-size:19px;line-height:1.45}
h3{font-size:17px;margin:0 0 4px}ul{margin:0 0 16px;padding-left:20px;color:var(--ink2)}li{margin:0 0 8px}main p a,main li a{text-decoration:underline}
.card{background:var(--card);border-radius:24px;padding:4px 20px;margin:0 0 16px}.card>*+*{border-top:1px solid var(--line)}
details summary{display:flex;justify-content:space-between;align-items:center;gap:16px;min-height:52px;padding:12px 0;font-weight:600;cursor:pointer;list-style:none}
summary::-webkit-details-marker{display:none}summary::after{content:"";flex:none;width:8px;height:8px;margin:0 4px 4px 0;border:solid var(--ink2);border-width:0 2px 2px 0;transform:rotate(45deg)}
details[open]>summary::after{transform:rotate(225deg);margin:4px 4px 0 0}details>p,details>ul{margin-top:0}
.steps{list-style:none;counter-reset:s;margin:0 0 16px;padding:4px 20px;color:var(--ink2)}.steps li{counter-increment:s;position:relative;margin:0;padding:14px 0 14px 42px}
.steps li::before{content:counter(s);position:absolute;left:0;top:13px;width:28px;height:28px;border-radius:14px;background:var(--fill);color:var(--ink);font-size:15px;font-weight:600;line-height:28px;text-align:center}
.address{display:block;margin:0 0 16px;padding:16px 20px;border-radius:16px;background:var(--card);color:var(--ink);font:600 17px/1.4 ui-monospace,SFMono-Regular,Menlo,monospace;overflow-wrap:anywhere;user-select:all;-webkit-user-select:all}
footer{display:flex;flex-wrap:wrap;gap:4px 24px;padding-top:24px;padding-bottom:48px;font-size:15px}footer a{line-height:44px}`;

/** Where people write to Topset. The privacy policy, terms and help all name it. */
export const CONTACT_EMAIL = "support@gettopset.app";

const FOOTER = `<footer><a href="/support">Help</a><a href="/ai">Connect your AI</a><a href="/privacy">Privacy</a><a href="/terms">Terms</a><a href="mailto:${CONTACT_EMAIL}">${CONTACT_EMAIL}</a></footer>`;

/** A whole page: `title` goes in the browser tab as "title · Topset", `body` in the page. */
export function staticPage(title: string, body: string): string {
  return page({
    title: `${title} · Topset`,
    style: STYLE,
    body: `<div class="top">${STACK}Topset</div><main>${body}</main>${FOOTER}`,
  });
}

/** A line that opens to its answer or its list. The browser opens it, so no script runs. */
export function fold(summary: string, inner: string): string {
  return `<details><summary>${summary}</summary>${inner}</details>`;
}
