// The whole report, as markup, from save_report's structured result. Pure:
// the same view and locale always give the same markup, so tests and the
// preview draw exactly what Claude and ChatGPT draw.
import { hardSets } from "./charts/hardSets.ts";
import { lifts } from "./charts/lifts.ts";
import { readiness } from "./charts/readiness.ts";
import { setsByWeek } from "./charts/setsByWeek.ts";
import { strength } from "./charts/strength.ts";
import type { ReportView, Tile } from "./figures.ts";
import { dateRange } from "./format.ts";
import { html } from "./html.ts";
import type { Html } from "./html.ts";

const LOGO = html`<svg class="logo" viewBox="0 0 24 24" aria-hidden="true">
  <rect x="3" y="4" width="18" height="4.2" rx="2.1" class="logo-top" />
  <rect x="3" y="10" width="18" height="4.2" rx="2.1" opacity=".85" />
  <rect x="3" y="16" width="18" height="4.2" rx="2.1" opacity=".55" />
</svg>`;

const KIND_WORDS = { weekly: "check-in", block: "block review" } as const;

function brandRow(kind: string | null): Html {
  return html`<div class="brand-row">
    ${LOGO}<span class="brand">Topset</span>${kind === null ? null : html`<span class="kind">${kind}</span>`}
  </div>`;
}

function header(view: ReportView, locale: string): Html {
  const { report, figures } = view;
  const sub = `${dateRange(report.period.from, report.period.to, locale)} · ${figures.program}`;
  return html`<header>
    ${brandRow(`${figures.author}’s ${KIND_WORDS[report.kind]}`)}
    <h1 class="title">${report.title}</h1>
    <p class="sub">${sub}</p>
  </header>`;
}

function stat(entry: Tile): Html {
  const suffix = entry.suffix === null ? null : html`<span class="stat-suffix"> ${entry.suffix}</span>`;
  return html`<div class="stat">
    <div class="stat-label">${entry.label}</div>
    <div class="stat-value">${entry.value}${suffix}</div>
    ${entry.detail === null ? null : html`<div class="stat-detail">${entry.detail}</div>`}
  </div>`;
}

function columns(left: readonly (Html | null)[], right: readonly (Html | null)[], even: boolean): Html {
  const sides = [left, right].filter((side) => side.some((part) => part !== null));
  let kind = even ? " cols-even" : "";
  if (sides.length < 2) {
    kind = " cols-one";
  }
  return html`<div class="cols${kind}">${sides.map((side) => html`<div class="col">${side}</div>`)}</div>`;
}

function weeklyBody(view: ReportView, locale: string): Html {
  const { volume, recovery } = view.figures;
  return html`${lifts(view.figures.lifts, locale, view.figures.units ?? "lb")}
  ${columns(
    [volume === null ? null : hardSets(volume, locale)],
    [recovery === null ? null : readiness(recovery, locale)],
    false,
  )}`;
}

function blockBody(view: ReportView, locale: string): Html {
  const { weeks, recovery, volume, lifts: all } = view.figures;
  const lastWeek = weeks?.at(-1)?.week ?? Math.max(1, ...all.map((lift) => lift.block?.to_week ?? 1));
  return html`${columns([strength(all, lastWeek, { locale, unit: view.figures.units ?? "lb" })], [weeks === null ? null : setsByWeek(weeks)], true)}
  ${columns(
    [volume === null ? null : hardSets(volume, locale)],
    [recovery === null ? null : readiness(recovery, locale)],
    true,
  )}`;
}

/** Shown in place of the button when the chat app would not open the link. */
export const LINK_BLOCKED = "This chat can’t open Topset. Find the report in the app under Program › Reports.";

function action(view: ReportView, linkBlocked: boolean): Html | null {
  const { proposal } = view.figures;
  if (proposal === null && view.app_link === null) {
    return null;
  }
  const text =
    proposal === null
      ? html`<div class="meta">Saved in Topset</div>
          <div class="action-title">See this report in the app</div>`
      : html`<div class="meta">${proposal.context}</div>
          <div class="action-title">${proposal.title}</div>`;
  let button: Html | null = null;
  if (view.app_link !== null) {
    button = linkBlocked
      ? html`<p class="meta link-blocked" role="status">${LINK_BLOCKED}</p>`
      : html`<button class="open" type="button" data-open="${view.app_link}">Open in Topset</button>`;
  }
  return html`<div class="action">
    <div class="action-text">${text}</div>
    ${button}
  </div>`;
}

function footer(view: ReportView): Html {
  const who = `${view.figures.author}’s ${KIND_WORDS[view.report.kind]}`;
  const saved = view.status === "saved" ? `saved to Topset as ${who}` : `${who}, shown here only and not saved`;
  return html`<footer class="foot">
    <p>Numbers and charts from Topset · ${saved}</p>
    ${view.figures.caveats.map((caveat) => html`<p>${caveat}</p>`)}
  </footer>`;
}

/** linkBlocked: the host refused to open app_link, so say where the report is instead. */
export function renderReport(view: ReportView, locale: string, linkBlocked = false): Html {
  const body = view.report.kind === "block" ? blockBody(view, locale) : weeklyBody(view, locale);
  return html`<article class="report" aria-label="${`Topset ${KIND_WORDS[view.report.kind]}: ${view.report.title}`}">
    ${header(view, locale)}
    <div class="stats">${view.figures.tiles.map((entry) => stat(entry))}</div>
    ${body} ${action(view, linkBlocked)} ${footer(view)}
  </article>`;
}

/** Drawn before the result arrives: the report's frame, no spinner. */
export function renderPending(): Html {
  return html`<article class="report pending" aria-busy="true" aria-label="Topset report, loading">
    ${brandRow("Saving the report…")}
    <div class="ghost"></div>
    <div class="ghost ghost-tall"></div>
  </article>`;
}

/** A plain message in the same frame: a cancelled call or an error. */
export function renderNotice(title: string, detail: string | null): Html {
  return html`<article class="report">
    ${brandRow(null)}
    <h1 class="title">${title}</h1>
    ${detail === null ? null : html`<p class="sub">${detail}</p>`}
  </article>`;
}
