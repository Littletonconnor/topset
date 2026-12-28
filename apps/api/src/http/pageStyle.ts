// The frame every page the API serves shares: the app's colours and shapes,
// the Topset mark on top, and the way to the other pages below. Light and
// dark follow the device. Plain HTML and CSS; no page here needs a script.
import { brandMarks } from "./brandMarks.ts";
import type { BrandMark } from "./brandMarks.ts";
import { ICON_PATH } from "./pageImages.ts";

/** The app's palette, type and shapes (packages/tokens), for every page. */
const BASE = `:root{color-scheme:dark light;--bg:#000;--card:#1C1C1E;--ink:#fff;--ink2:rgba(235,235,245,.62);--line:rgba(255,255,255,.12);--fill:rgba(255,255,255,.1);--accent:#0071E3;--on:#fff;--link:#409CFF;--alert:#FF6961}
@media (prefers-color-scheme:light){:root{--bg:#F2F2F7;--card:#fff;--ink:#000;--ink2:rgba(60,60,67,.78);--line:rgba(60,60,67,.18);--fill:rgba(0,0,0,.06);--link:#0066CC;--alert:#D70015}}
*{box-sizing:border-box}[hidden]{display:none!important}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",system-ui,sans-serif;-webkit-text-size-adjust:100%}
h1{font-size:34px;line-height:1.15;letter-spacing:-.01em;margin:0 0 8px;text-wrap:balance}h2{font-size:22px;line-height:1.25;margin:40px 0 12px}
p{margin:0 0 16px;color:var(--ink2);text-wrap:pretty}b{color:var(--ink);font-weight:600}a{color:var(--link);text-decoration:none}a:hover{text-decoration:underline}
:focus-visible{outline:3px solid var(--link);outline-offset:2px}
.mark{width:56px;height:56px;border-radius:13px;display:flex;align-items:center;justify-content:center;flex:none}.mark svg{width:100%;height:100%}
.go,.quiet{display:block;width:100%;min-height:50px;font:inherit;font-weight:600;line-height:24px;padding:13px 20px;border:0;border-radius:25px;text-align:center;cursor:pointer}
.go{background:var(--accent);color:var(--on)}.go:hover{text-decoration:none}.quiet{background:none;color:var(--link)}button:disabled{opacity:.5;cursor:default}`;

const ESCAPES: Readonly<Record<string, string>> = {
  "&": "&amp;",
  "<": "&lt;",
  ">": "&gt;",
  '"': "&quot;",
  "'": "&#39;",
};

/** Text someone typed, safe inside a page. */
export const escaped = (text: string): string => text.replaceAll(/[&<>"']/g, (char) => ESCAPES[char] ?? char);

/** One mark as a tile, from Topset's own constants, never request data. */
export function markHtml(mark: BrandMark): string {
  return `<span class="mark" aria-hidden="true" style="background:${mark.tile};box-shadow:inset 0 0 0 1px ${mark.edge}">${mark.inner}</span>`;
}

/** Topset's own icon. */
export const STACK = markHtml(brandMarks.stack);

export interface PageParts {
  /** The browser tab's title, already escaped. */
  readonly title: string;
  /** Rules this page adds to the shared ones. */
  readonly style: string;
  readonly body: string;
  /** More for the head, such as a link preview's tags. */
  readonly head?: string;
}

/** A whole page in the shared look. */
export function page({ title, style, body, head = "" }: PageParts): string {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title><link rel="icon" href="${ICON_PATH}"><link rel="apple-touch-icon" href="${ICON_PATH}">${head}<style>${BASE}
${style}</style></head><body>${body}</body></html>`;
}

/** The picture across the top of a sent program's or workout's page, edge to edge on a phone. */
export const TOP_PICTURE = ".top{display:block;width:calc(100% + 40px);height:auto;margin:0 -20px 24px}";

const CARD_STYLE = `main{max-width:420px;min-height:100vh;min-height:100dvh;margin:0 auto;padding:48px 20px;display:flex;flex-direction:column;justify-content:center;text-align:center}
.mark{margin:0 auto 24px}h1{font-size:28px}.go{margin-top:8px}.note{font-size:15px;margin:20px 0 0}`;

export interface LinkPageParts {
  /** The heading, already escaped; also the tab's title. */
  readonly title: string;
  readonly text: string;
  /** A button into the app. */
  readonly button?: { readonly label: string; readonly href: string };
  readonly note?: string;
  readonly head?: string;
}

/** A page that says one thing, centred: a link into the app, or why there is nothing here. */
export function linkPage({ title, text, button, note, head = "" }: LinkPageParts): string {
  const go = button === undefined ? "" : `<a class="go" href="${button.href}">${button.label}</a>`;
  const more = note === undefined ? "" : `<p class="note">${note}</p>`;
  const body = `<main>${STACK}<h1>${title}</h1><p>${text}</p>${go}${more}</main>`;
  return page({ title: `${title} · Topset`, style: CARD_STYLE, head, body });
}
