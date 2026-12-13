// The weekly lifts list: name and top set, an e1RM sparkline, and this week's
// e1RM with its change. A rising change reads in the accent ink; a fall or no
// change stays neutral, because a dip in one week is not a warning.
import type { Lift } from "../figures.ts";
import { signedLoad, wholeLoad } from "../format.ts";
import type { WeightUnit } from "../format.ts";
import { html } from "../html.ts";
import type { Html } from "../html.ts";
import { hasTrend, sparkline } from "./sparkline.ts";

function chip(lift: Lift): Html | null {
  if (lift.flag === null) {
    return null;
  }
  return html`<span class="chip chip-${lift.flag}">${lift.flag === "pr" ? "PR" : "Stall"}</span>`;
}

function now(lift: Lift, locale: string, unit: WeightUnit): Html {
  const value =
    lift.e1rm_lb === null
      ? null
      : html`<div class="lift-e1rm">${wholeLoad(lift.e1rm_lb, locale, unit)}<span class="unit"> ${unit}</span></div>`;
  const delta = lift.change_lb === null ? null : signedLoad(lift.change_lb, locale, unit);
  const words = delta === "=" ? "No change" : `${delta ?? ""} ${unit}`;
  const rising = delta?.startsWith("+") === true;
  const change = delta === null ? null : html`<div class="delta num${rising ? " delta-up" : ""}">${words}</div>`;
  return html`<div class="lift-now">${value}${change}</div>`;
}

function row(lift: Lift, locale: string, unit: WeightUnit): Html {
  const thin = hasTrend(lift) ? null : html`<span class="caption">Not enough sessions for a trend</span>`;
  return html`<div class="lift">
    <div class="lift-id">
      <div class="lift-title"><span class="lift-name">${lift.exercise.name}</span>${chip(lift)}</div>
      ${lift.top_set === null ? null : html`<div class="meta num">Top set ${lift.top_set}</div>`}
    </div>
    <div class="lift-chart">${sparkline(lift, locale, unit)}${thin}</div>
    ${now(lift, locale, unit)}
  </div>`;
}

export function lifts(rows: readonly Lift[], locale: string, unit: WeightUnit): Html | null {
  if (rows.length === 0) {
    return null;
  }
  const weeks = rows[0]?.e1rm_by_week.length ?? 0;
  const span = weeks > 1 ? `Best e1RM · last ${weeks} weeks` : "Best e1RM · this week";
  return html`<section class="sec">
    <div class="sec-head">
      <h2 class="sec-title">Lifts</h2>
      <span class="sec-meta">${span}</span>
    </div>
    ${rows.map((lift) => row(lift, locale, unit))}
  </section>`;
}
