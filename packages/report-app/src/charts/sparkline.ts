// e1RM sparkline: best e1RM each week, oldest first. The reported week is the
// last point, drawn in accent; history is a quiet line. The value sits beside
// the chart, so the chart carries no label; each week shows on hover. Under 3 exposures it
// draws dots only, because a line through one or two sessions implies a trend
// that is not there.
import type { Lift } from "../figures.ts";
import { shortDay, wholeLoad } from "../format.ts";
import type { WeightUnit } from "../format.ts";
import { coord, html } from "../html.ts";
import type { Html } from "../html.ts";

const WIDTH = 190;
const HEIGHT = 40;
const LEFT = 4;
const RIGHT = WIDTH - 6;
const TOP = 6;
const BOTTOM = HEIGHT - 6;
export const MIN_EXPOSURES_FOR_TREND = 3;

interface Point {
  readonly x: number;
  readonly y: number;
  readonly lb: number;
  readonly week: string;
}

function points(weeks: Lift["e1rm_by_week"]): Point[] {
  const values = weeks.flatMap((week) => (week.e1rm_lb === null ? [] : [week.e1rm_lb]));
  const low = Math.min(...values);
  const high = Math.max(...values);
  const span = high - low;
  const step = weeks.length > 1 ? (RIGHT - LEFT) / (weeks.length - 1) : 0;
  return weeks.flatMap((week, index) => {
    if (week.e1rm_lb === null) {
      return [];
    }
    const y = span === 0 ? (TOP + BOTTOM) / 2 : BOTTOM - ((week.e1rm_lb - low) / span) * (BOTTOM - TOP);
    return [{ x: weeks.length > 1 ? LEFT + step * index : RIGHT, y, lb: week.e1rm_lb, week: week.week_of }];
  });
}

function label(lift: Lift, locale: string, unit: WeightUnit): string {
  const values = lift.e1rm_by_week.map((week) =>
    week.e1rm_lb === null ? "no session" : wholeLoad(week.e1rm_lb, locale, unit),
  );
  const weeks = lift.e1rm_by_week.length;
  const span = weeks > 1 ? `by week, last ${weeks} weeks` : "this week";
  return `${lift.exercise.name}, best e1RM ${span}: ${values.join(", ")} ${unit}`;
}

export function hasTrend(lift: Lift): boolean {
  const known = lift.e1rm_by_week.filter((week) => week.e1rm_lb !== null).length;
  return lift.exposures >= MIN_EXPOSURES_FOR_TREND && known >= 2;
}

function line(all: readonly Point[]): Html {
  const path = all.map((point) => `${coord(point.x)},${coord(point.y)}`).join(" ");
  const last = all.at(-1);
  const before = all.at(-2);
  const tail =
    last !== undefined && before !== undefined
      ? html`<line
          class="spark-now"
          x1="${coord(before.x)}"
          y1="${coord(before.y)}"
          x2="${coord(last.x)}"
          y2="${coord(last.y)}"
        />`
      : null;
  return html`<polyline class="spark-line" points="${path}" />${tail}`;
}

function hits(all: readonly Point[], locale: string, unit: WeightUnit): Html[] {
  return all.map(
    (point) =>
      html`<circle
        class="spark-hit"
        cx="${coord(point.x)}"
        cy="${coord(point.y)}"
        r="10"
        data-tip="${`Week of ${shortDay(point.week, locale)}: ${wholeLoad(point.lb, locale, unit)} ${unit}`}"
      />`,
  );
}

export function sparkline(lift: Lift, locale: string, unit: WeightUnit): Html {
  const all = points(lift.e1rm_by_week);
  const trend = hasTrend(lift);
  const lastIsReported = lift.e1rm_by_week.at(-1)?.e1rm_lb !== null;
  const dots = all.map((point, index) => {
    const now = lastIsReported && index === all.length - 1;
    if (trend && !now) {
      return null;
    }
    return html`<circle
      class="${now ? "spark-dot-now" : "spark-dot"}"
      cx="${coord(point.x)}"
      cy="${coord(point.y)}"
      r="${now ? 4 : 3}"
    />`;
  });
  return html`<svg class="spark" viewBox="0 0 ${WIDTH} ${HEIGHT}" role="img" aria-label="${label(lift, locale, unit)}">
    ${trend ? line(all) : null}${dots}${hits(all, locale, unit)}
  </svg>`;
}
