// The app's entry: connects to the chat app, waits for save_report's result,
// parses it, and draws the report. Theme and locale follow the host; the
// height is reported back so the chat sizes the frame to the report.
import { Bridge, isRecord, readHostContext } from "./bridge.ts";
import type { HostContext, Port } from "./bridge.ts";
import { config } from "zod/mini";
import { ReportView } from "./figures.ts";
import type { Html } from "./html.ts";
import { renderNotice, renderPending, renderReport } from "./render.ts";
import { tooltips } from "./tooltip.ts";

// The chat's sandbox forbids eval; tell Zod not to try compiling parsers.
config({ jitless: true });

const root = document.getElementById("report") ?? document.body;
const context: HostContext = { theme: null, locale: null };
let markup: () => Html = renderPending;
let linkBlocked = false;

function locale(): string {
  return context.locale ?? navigator.language;
}

function draw(): void {
  const theme = context.theme;
  if (theme === null) {
    delete document.documentElement.dataset.theme;
  } else {
    document.documentElement.dataset.theme = theme;
  }
  document.documentElement.lang = locale();
  root.innerHTML = markup().value;
}

function firstText(content: unknown): string | null {
  if (!Array.isArray(content)) {
    return null;
  }
  const block: unknown = content.find((item: unknown) => isRecord(item) && item.type === "text");
  return isRecord(block) && typeof block.text === "string" ? block.text : null;
}

function showResult(result: Record<string, unknown>): void {
  if (result.isError === true) {
    const detail = firstText(result.content);
    markup = () => renderNotice("The report wasn’t saved.", detail);
  } else {
    const parsed = ReportView.safeParse(result.structuredContent);
    markup = parsed.success
      ? () => renderReport(parsed.data, locale(), linkBlocked)
      : () => renderNotice("This report can’t be drawn here.", "The numbers are in the reply above.");
  }
  draw();
}

function mergeContext(update: Partial<HostContext>): void {
  Object.assign(context, update);
  draw();
}

const port: Port = {
  post: (message) => {
    window.parent.postMessage(message, "*");
  },
  listen: (handler) => {
    window.addEventListener("message", (event) => {
      if (event.source === window.parent) {
        handler(event.data);
      }
    });
  },
};

const bridge = new Bridge(port, {
  toolResult: showResult,
  toolCancelled: () => {
    markup = () => renderNotice("The report wasn’t saved.", "The call was cancelled before it finished.");
    draw();
  },
  hostContext: mergeContext,
});

/** ChatGPT also exposes the result on window.openai; reading it draws before the handshake ends. */
function readOpenAiGlobals(): void {
  const openai: unknown = Reflect.get(globalThis, "openai");
  if (!isRecord(openai)) {
    return;
  }
  Object.assign(context, readHostContext(openai));
  if (isRecord(openai.toolOutput)) {
    showResult({ structuredContent: openai.toolOutput });
  }
}

function reportSize(): void {
  let frame = 0;
  let last = "";
  new ResizeObserver(() => {
    cancelAnimationFrame(frame);
    frame = requestAnimationFrame(() => {
      const rect = document.documentElement.getBoundingClientRect();
      const size = `${Math.ceil(rect.width)}x${Math.ceil(rect.height)}`;
      if (size === last) {
        return;
      }
      last = size;
      bridge.sizeChanged(Math.ceil(rect.width), Math.ceil(rect.height));
    });
  }).observe(document.documentElement);
}

/** The host refused or cannot open links: replace the button with where to find the report. */
function blockLinks(): void {
  linkBlocked = true;
  draw();
}

root.addEventListener("click", (event) => {
  const target = event.target instanceof Element ? event.target.closest("[data-open]") : null;
  const url = target?.getAttribute("data-open");
  if (url === null || url === undefined) {
    return;
  }
  bridge.openLink(url).catch((error: unknown) => {
    bridge.notify("notifications/message", { level: "warning", data: `Could not open ${url}: ${String(error)}` });
    blockLinks();
  });
});

readOpenAiGlobals();
draw();
tooltips(root);
reportSize();
try {
  const { context: update, canOpenLinks } = await bridge.connect();
  linkBlocked = !canOpenLinks;
  mergeContext(update);
} catch (error: unknown) {
  bridge.notify("notifications/message", { level: "error", data: `Handshake failed: ${String(error)}` });
}
