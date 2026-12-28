// The tiles the consent page shows: Topset's Stack icon, and for an AI app
// Topset has recognised by its redirect address, that app's initials on a
// colour close to its own (not its logo: the brands' rules need approval).

export interface BrandMark {
  /** CSS background of the tile. */
  readonly tile: string;
  /** Hairline around the tile, so it shows on the page's background. */
  readonly edge: string;
  /** The tile's content: initials, or Topset's own SVG. */
  readonly inner: string;
}

const letters = (text: string, ink: string, size: number): string =>
  `<b style="color:${ink};font-size:${size}px;font-weight:800">${text}</b>`;

const stack = `<svg viewBox="0 0 24 24"><rect x="8.64" y="6.12" width="6.72" height="3.12" rx="1.56" fill="#0A84FF"/><rect x="6.72" y="10.44" width="10.56" height="3.12" rx="1.56" fill="#E8E8EA"/><rect x="4.8" y="14.76" width="14.4" height="3.12" rx="1.56" fill="#E8E8EA"/></svg>`;

/** Keyed by the name the consent service gives a verified client. */
const byClientName: Readonly<Record<string, BrandMark>> = {
  Claude: { tile: "#D97757", edge: "transparent", inner: letters("C", "#fff", 24) },
  ChatGPT: { tile: "#000", edge: "rgba(255,255,255,.24)", inner: letters("GPT", "#fff", 17) },
  Gemini: {
    tile: "linear-gradient(135deg,#4285F4 0%,#9B72CB 62%,#D96570 100%)",
    edge: "transparent",
    inner: letters("G", "#fff", 24),
  },
  Grok: { tile: "#fff", edge: "rgba(0,0,0,.2)", inner: letters("GK", "#000", 20) },
  "Grok Build": { tile: "#fff", edge: "rgba(0,0,0,.2)", inner: letters("GB", "#000", 20) },
};

export const brandMarks = {
  stack: { tile: "linear-gradient(#1C1C1E,#000)", edge: "rgba(255,255,255,.12)", inner: stack } satisfies BrandMark,
  byClientName,
};
