// Strength change across a block: e1RM start → end for each lift, on one
// shared axis in pounds, so a longer bar is always a bigger change. A lift
// that lost strength draws left of zero; no change draws a hairline and "=".
import type { Lift } from "../figures.ts";
import { signed, wholeLb } from "../format.ts";
import { html } from "../html.ts";
import type { Html } from "../html.ts";

type BlockLift = Lift & { block: NonNullable<Lift["block"]> };

function span(lift: BlockLift, lastWeek: number): string | null {
  const { from_week: from, to_week: to } = lift.block;
  if (from > 1 && to >= lastWeek) {
    return `from wk ${from}`;
  }
  if (to < lastWeek) {
    return `wks ${from}–${to}`;
  }
  return null;
}

function bar(change: number, low: number, high: number): Html {
  const range = high - low || 1;
  const zero = ((0 - low) / range) * 100;
  if (Math.round(change) === 0) {
    return html`<span class="st-zero" style="left:${zero}%"></span>`;
  }
  const width = (Math.abs(change) / range) * 100;
  const left = change > 0 ? zero : zero - width;
  return html`<span class="st-bar${change < 0 ? " st-down" : ""}" style="left:${left}%;width:${width}%"></span>`;
}

function row(lift: BlockLift, axis: { low: number; high: number; lastWeek: number }, locale: string): Html {
  const { start_lb: start, end_lb: end, change_lb: change } = lift.block;
  const note = span(lift, axis.lastWeek);
  const range = `${wholeLb(start, locale)} → ${wholeLb(end, locale)}${note === null ? "" : ` · ${note}`}`;
  return html`<div
    class="st-row"
    data-tip="${`${lift.exercise.name}: ${wholeLb(start, locale)} → ${wholeLb(end, locale)} lb (${signed(change, locale)})`}"
  >
    <span class="st-name"
      ><span class="lift-name">${lift.exercise.name}</span><span class="meta num">${range}</span></span
    >
    <span class="st-track">${bar(change, axis.low, axis.high)}</span>
    <span class="st-change num">${signed(change, locale)}</span>
  </div>`;
}

function label(lifts: readonly BlockLift[], locale: string): string {
  const rows = lifts.map(
    (lift) =>
      `${lift.exercise.name} ${wholeLb(lift.block.start_lb, locale)} to ${wholeLb(lift.block.end_lb, locale)} lb, ${signed(lift.block.change_lb, locale)}`,
  );
  return `e1RM change across the block: ${rows.join("; ")}`;
}

export function strength(lifts: readonly Lift[], lastWeek: number, locale: string): Html | null {
  const withBlock = lifts.flatMap((lift) => (lift.block === null ? [] : [{ ...lift, block: lift.block }]));
  if (withBlock.length === 0) {
    return null;
  }
  const changes = withBlock.map((lift) => lift.block.change_lb);
  const axis = { low: Math.min(0, ...changes), high: Math.max(0, ...changes), lastWeek };
  return html`<section class="sec">
    <div class="sec-head">
      <h2 class="sec-title">Strength</h2>
      <span class="sec-meta">e1RM change, week 1 → ${lastWeek}</span>
    </div>
    <div class="st" role="img" aria-label="${label(withBlock, locale)}">
      ${withBlock.map((lift) => row(lift, axis, locale))}
    </div>
    <p class="caption">Best e1RM in week 1 against week ${lastWeek}, in pounds, on one scale.</p>
  </section>`;
}
