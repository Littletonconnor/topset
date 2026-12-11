// Hard sets per muscle group: a bar for the sets done, a band for the target
// range, a tick for the comparison period. One shared scale for every row, so
// rows compare by length. A flag is always a word, never colour alone.
import type { Volume, VolumeGroup } from "../figures.ts";
import { sets } from "../format.ts";
import { html } from "../html.ts";
import type { Html } from "../html.ts";

const FLAG_WORDS: Readonly<Record<NonNullable<VolumeGroup["flag"]>, string>> = {
  under: "Under",
  low: "Low",
  over: "Over",
};

function percent(value: number, scale: number): string {
  return `${Math.round((value / scale) * 1000) / 10}%`;
}

function scaleOf(groups: readonly VolumeGroup[]): number {
  const largest = Math.max(1, ...groups.map((group) => Math.max(group.sets, group.target_max, group.prior ?? 0)));
  return largest * 1.06;
}

function groupLabel(group: VolumeGroup, volume: Volume, locale: string): string {
  const parts = [
    `${group.label} ${sets(group.sets, locale)} hard sets`,
    `target ${sets(group.target_min, locale)} to ${sets(group.target_max, locale)}`,
  ];
  if (group.prior !== null && volume.compare_label !== null) {
    parts.push(`${volume.compare_label} ${sets(group.prior, locale)}`);
  }
  if (group.flag !== null) {
    parts.push(FLAG_WORDS[group.flag]);
  }
  return parts.join(", ");
}

interface Frame {
  readonly volume: Volume;
  readonly scale: number;
  readonly locale: string;
}

function row(group: VolumeGroup, { volume, scale, locale }: Frame): Html {
  const band = `left:${percent(group.target_min, scale)};width:${percent(group.target_max - group.target_min, scale)}`;
  const tick =
    group.prior === null ? null : html`<span class="hs-tick" style="left:${percent(group.prior, scale)}"></span>`;
  const flag = group.flag === null ? null : html` <span class="flag-word">${FLAG_WORDS[group.flag]}</span>`;
  return html`<div class="hs-row" data-tip="${groupLabel(group, volume, locale)}">
    <span class="hs-name">${group.label}</span>
    <span class="hs-track"
      ><span class="hs-band" style="${band}"></span
      ><span class="hs-bar" style="width:${percent(group.sets, scale)}"></span>${tick}</span
    >
    <span class="hs-value num">${sets(group.sets, locale)}${flag}</span>
  </div>`;
}

export function hardSets(volume: Volume, locale: string): Html {
  const scale = scaleOf(volume.groups);
  const summary = volume.groups.map((group) => groupLabel(group, volume, locale)).join("; ");
  const tickKey =
    volume.compare_label === null
      ? null
      : html`<span class="key"><span class="key-tick"></span>${volume.compare_label}</span>`;
  return html`<section class="sec">
    <div class="sec-head">
      <h2 class="sec-title">Hard sets</h2>
      <span class="sec-meta">${volume.per_week ? "By muscle group · a week" : "By muscle group"}</span>
    </div>
    <div class="hs" role="img" aria-label="${`Hard sets per muscle group: ${summary}`}">
      ${volume.groups.map((group) => row(group, { volume, scale, locale }))}
    </div>
    <div class="keys" aria-hidden="true">
      <span class="key"><span class="key-swatch key-band"></span>Target range</span>${tickKey}
    </div>
  </section>`;
}
