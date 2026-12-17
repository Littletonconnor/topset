// The look shared by the plain pages the API serves outside the app: the
// privacy policy, the terms and help. Light and dark follow the device; no
// script runs.

const STYLE = `:root{color-scheme:dark light;--bg:#000;--ink:#fff;--ink2:rgba(235,235,245,.62)}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--ink:#000;--ink2:rgba(60,60,67,.78)}}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif}
main{max-width:640px;margin:0 auto;padding:48px 20px 64px}h1{font-size:32px;line-height:1.15;margin:0 0 4px}
h2{font-size:20px;margin:32px 0 8px}h3{font-size:17px;margin:20px 0 4px}p,li{color:var(--ink2)}p{margin:0 0 12px}ul{margin:0 0 12px;padding-left:20px}li{margin:0 0 6px}b{color:var(--ink)}a{color:inherit}`;

/** Where people write to Topset. The privacy policy, terms and help all name it. */
export const CONTACT_EMAIL = "support@gettopset.app";

/** A whole page: `title` goes in the browser tab as "title · Topset", `body` in the page. */
export function staticPage(title: string, body: string): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title} · Topset</title><style>${STYLE}</style></head><body><main>${body}</main></body></html>`;
}
