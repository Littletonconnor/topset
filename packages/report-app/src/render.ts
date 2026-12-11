// The whole report, as markup, from save_report's structured result. Pure:
// the same view and locale always give the same markup, so tests and the
// preview draw exactly what Claude and ChatGPT draw.
import { hardSets } from "./charts/hardSets.ts";
import { readiness } from "./charts/readiness.ts";
import { hasTrend, sparkline } from "./charts/sparkline.ts";
import { setsByWeek } from "./charts/setsByWeek.ts";
import { strength } from "./charts/strength.ts";
import type { Lift, ReportView, Tile } from "./figures.ts";
import { dateRange, signed, wholeLb } from "./format.ts";
import { html, type Html } from "./html.ts";

const LOGO = html`<svg class="logo" viewBox="0 0 24 24" aria-hidden="true">
  <rect x="3" y="4" width="18" height="4.2" rx="2.1" class="logo-top" />
  <rect x="3" y="10" width="18" height="4.2" rx="2.1" opacity=".85" />
  <rect x="3" y="16" width="18" height="4.2" rx="2.1" opacity=".55" />
</svg>`;

const KIND_WORDS = { weekly: "check-in", block: "block review" } as const;

function header(view: ReportView, locale: string): Html {
  const { report, figures } = view;
  const byline = [report.title, dateRange(report.period.from, report.period.to, locale), figures.program].join(" · ");
  return html`<header class="head">
    ${LOGO}<span class="brand">Topset</span><span class="byline">${byline}</span>
  </header>`;
}

function tile(entry: Tile): Html {
  const suffix = entry.suffix === null ? null : html`<span class="tile-suffix"> ${entry.suffix}</span>`;
  return html`<div class="tile">
    <div class="tile-label">${entry.label}</div>
    <div class="tile-value num">${entry.value}${suffix}</div>
    ${entry.detail === null ? null : html`<div class="tile-detail num">${entry.detail}</div>`}
  </div>`;
}

function flag(lift: Lift): Html | null {
  if (lift.flag === null) return null;
  return html`<span class="chip chip-${lift.flag}">${lift.flag === "pr" ? "PR" : "Stall"}</span>`;
}

function liftRow(lift: Lift, locale: string): Html {
  const value =
    lift.e1rm_lb === null
      ? null
      : html`<div class="lift-e1rm num">${wholeLb(lift.e1rm_lb, locale)}<span class="unit"> lb</span></div>`;
  const change =
    lift.change_lb === null ? null : html`<div class="meta num">e1RM ${signed(lift.change_lb, locale)}</div>`;
  const thin = hasTrend(lift) ? null : html`<span class="caption">Not enough sessions for a trend</span>`;
  return html`<div class="lift">
    <div class="lift-id">
      <div class="lift-title"><span class="lift-name">${lift.exercise.name}</span>${flag(lift)}</div>
      ${lift.top_set === null ? null : html`<div class="meta num">Top set ${lift.top_set}</div>`}
    </div>
    <div class="lift-chart">${sparkline(lift, locale)}${thin}</div>
    <div class="lift-now">${value}${change}</div>
  </div>`;
}

function lifts(view: ReportView, locale: string): Html | null {
  const rows = view.figures.lifts;
  if (rows.length === 0) return null;
  const weeks = rows[0]?.e1rm_by_week.length ?? 0;
  const span = weeks > 1 ? `last ${weeks} weeks` : "this week";
  return html`<section class="card">
    <h2 class="label">Lifts · e1RM, ${span}</h2>
    ${rows.map((lift) => liftRow(lift, locale))}
  </section>`;
}

function weeklyBody(view: ReportView, locale: string): Html {
  const { volume, recovery } = view.figures;
  const pair = [
    volume === null ? null : hardSets(volume, locale),
    recovery === null ? null : readiness(recovery, locale),
  ];
  return html`${lifts(view, locale)}
    <div class="pair${pair.includes(null) ? " pair-one" : ""}">${pair}</div>`;
}

function blockBody(view: ReportView, locale: string): Html {
  const { weeks, recovery, volume, lifts: all } = view.figures;
  const lastWeek = weeks?.at(-1)?.week ?? Math.max(1, ...all.map((lift) => lift.block?.to_week ?? 1));
  const right = [weeks === null ? null : setsByWeek(weeks), recovery === null ? null : readiness(recovery, locale)];
  return html`<div class="pair pair-block">
    <div class="stack">${strength(all, lastWeek, locale)}${volume === null ? null : hardSets(volume, locale)}</div>
    <div class="stack">${right}</div>
  </div>`;
}

/** Shown in place of the button when the chat app would not open the link. */
export const LINK_BLOCKED = "This chat can’t open Topset. Find the report in the app under Program › Reports.";

function action(view: ReportView, linkBlocked: boolean): Html | null {
  const { proposal } = view.figures;
  if (proposal === null && view.app_link === null) return null;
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
    <div class="tiles">${view.figures.tiles.map((entry) => tile(entry))}</div>
    ${body} ${action(view, linkBlocked)} ${footer(view)}
  </article>`;
}

/** Drawn before the result arrives: the report's frame, no spinner. */
export function renderPending(): Html {
  return html`<article class="report pending" aria-busy="true" aria-label="Topset report, loading">
    <header class="head">${LOGO}<span class="brand">Topset</span><span class="byline">Saving the report…</span></header>
    <div class="tiles">
      <div class="tile"></div>
      <div class="tile"></div>
      <div class="tile"></div>
      <div class="tile"></div>
    </div>
    <section class="card ghost"></section>
  </article>`;
}

/** A plain message in the same frame: a cancelled call or an error. */
export function renderNotice(title: string, detail: string | null): Html {
  return html`<article class="report">
    <header class="head">${LOGO}<span class="brand">Topset</span></header>
    <section class="card">
      <p class="action-title">${title}</p>
      ${detail === null ? null : html`<p class="meta">${detail}</p>`}
    </section>
  </article>`;
}
