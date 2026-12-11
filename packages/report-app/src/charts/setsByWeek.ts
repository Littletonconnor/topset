// Sets by week across a block: a filled bar for sets done inside a dashed
// outline for sets planned. Deload weeks and missed sessions are labelled on
// the bar, in words.
import type { Week } from "../figures.ts";
import { html } from "../html.ts";
import type { Html } from "../html.ts";

function note(week: Week): string | null {
  if (week.missed.length > 0) {
    return `${week.missed.length} missed`;
  }
  return week.deload ? "Deload" : null;
}

function percent(value: number, scale: number): string {
  return `${Math.round((value / scale) * 1000) / 10}%`;
}

function column(week: Week, scale: number): Html {
  const label = note(week);
  return html`<span class="sw-col" data-tip="${describe(week)}">
    <span class="sw-plot">
      <span class="sw-planned" style="height:${percent(week.sets_planned, scale)}"></span>
      <span class="sw-done" style="height:${percent(Math.min(week.sets_done, scale), scale)}"></span>
      ${label === null ? null : html`<span class="sw-note" style="bottom:${percent(Math.max(week.sets_planned, week.sets_done), scale)}">${label}</span>`}
    </span>
    <span class="sw-week">W${week.week}</span>
  </span>`;
}

function describe(week: Week): string {
  const extra = note(week);
  return `Week ${week.week}: ${week.sets_done} of ${week.sets_planned} sets${extra === null ? "" : `, ${extra}`}`;
}

function summary(weeks: readonly Week[]): string {
  return `Sets by week, done against planned: ${weeks.map((week) => describe(week)).join("; ")}`;
}

export function setsByWeek(weeks: readonly Week[]): Html {
  const scale = Math.max(1, ...weeks.map((week) => Math.max(week.sets_planned, week.sets_done))) * 1.12;
  return html`<section class="sec">
    <div class="sec-head">
      <h2 class="sec-title">Sets by week</h2>
      <span class="sec-meta">Done against planned</span>
    </div>
    <div class="sw" role="img" aria-label="${summary(weeks)}">${weeks.map((week) => column(week, scale))}</div>
    <div class="keys" aria-hidden="true">
      <span class="key"><span class="key-swatch key-done"></span>Done</span
      ><span class="key"><span class="key-swatch key-planned"></span>Planned</span>
    </div>
  </section>`;
}
