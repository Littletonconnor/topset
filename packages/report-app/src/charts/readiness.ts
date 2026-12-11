// Readiness by day: a strip of seven for a week, a grid of weeks for a block.
// Each band has its word in the legend and in every cell's label, so the
// colour is never the only signal.
import type { ReadinessBand, Recovery } from "../figures.ts";
import { longDay, weekdayInitial } from "../format.ts";
import { html } from "../html.ts";
import type { Html } from "../html.ts";

type Day = Recovery["days"][number];

export const BAND_WORDS: Readonly<Record<ReadinessBand, string>> = {
  green: "Recovered",
  yellow: "Take it steady",
  red: "Go lighter",
};

const BANDS: readonly ReadinessBand[] = ["green", "yellow", "red"];

function word(day: Day): string {
  return day.band === null ? "No reading" : BAND_WORDS[day.band];
}

function cell(day: Day, locale: string): Html {
  return html`<span
    class="rd-cell rd-${day.band ?? "none"}"
    data-tip="${`${longDay(day.date, locale)}: ${word(day)}`}"
  ></span>`;
}

function legend(days: readonly Day[]): Html {
  const counts = BANDS.map((band) => ({ band, count: days.filter((day) => day.band === band).length }));
  return html`<div class="keys">
    ${counts
      .filter((entry) => entry.count > 0)
      .map(
        (entry) =>
          html`<span class="key"
            ><span class="key-swatch rd-${entry.band}"></span>${entry.count} ${BAND_WORDS[entry.band]}</span
          >`,
      )}
  </div>`;
}

function summary(days: readonly Day[], locale: string): string {
  return `Readiness by day: ${days.map((day) => `${longDay(day.date, locale)} ${word(day)}`).join("; ")}`;
}

function chunk(days: readonly Day[]): Day[][] {
  const weeks: Day[][] = [];
  for (let start = 0; start < days.length; start += 7) {
    weeks.push(days.slice(start, start + 7));
  }
  return weeks;
}

function strip(days: readonly Day[], locale: string): Html {
  return html`<div class="rd-strip">
    ${days.map(
      (day) =>
        html`<span class="rd-day"
          >${cell(day, locale)}<span class="rd-initial">${weekdayInitial(day.date, locale)}</span></span
        >`,
    )}
  </div>`;
}

function grid(days: readonly Day[], locale: string): Html {
  const weeks = chunk(days);
  const header = (weeks[0] ?? []).map(
    (day) => html`<span class="rd-initial">${weekdayInitial(day.date, locale)}</span>`,
  );
  const rows = weeks.map(
    (week, index) => html`<span class="rd-week">W${index + 1}</span>${week.map((day) => cell(day, locale))}`,
  );
  return html`<div class="rd-grid"><span></span>${header}${rows}</div>`;
}

export function readiness(recovery: Recovery, locale: string): Html {
  const days = recovery.days;
  const body = days.length > 7 ? grid(days, locale) : strip(days, locale);
  const span = days.length > 7 ? "Readiness · each day" : "Readiness · this week";
  return html`<section class="sec">
    <div class="sec-head">
      <h2 class="sec-title">Recovery</h2>
      <span class="sec-meta">${span}</span>
    </div>
    <div role="img" aria-label="${summary(days, locale)}">${body}</div>
    ${legend(days)}
  </section>`;
}
