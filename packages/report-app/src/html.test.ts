import { describe, expect, it } from "vitest";
import { coord, escapeText, html } from "./html.ts";

describe("html", () => {
  it("escapes every interpolated string", () => {
    const name = `<img src=x onerror="alert(1)">`;
    expect(html`<b>${name}</b>`.value).toBe("<b>&lt;img src=x onerror=&quot;alert(1)&quot;&gt;</b>");
  });

  it("passes nested html through and drops null, undefined and false", () => {
    const inner = html`<i>${"a & b"}</i>`;
    expect(html`${inner}${null}${undefined}${false}${[inner, 3]}`.value).toBe("<i>a &amp; b</i><i>a &amp; b</i>3");
  });

  it("escapes quotes so values are safe inside attributes", () => {
    expect(escapeText(`'"`)).toBe("&#39;&quot;");
  });

  it("rounds coordinates to one decimal", () => {
    expect(coord(12.345)).toBe("12.3");
    expect(coord(4)).toBe("4");
  });
});
