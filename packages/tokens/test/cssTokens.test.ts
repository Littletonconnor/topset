// The marketing site's colours come from the same tokens as the app's.
import { expect, it } from "vitest";
import raw from "../tokens.json" with { type: "json" };
import { cssTokens } from "../src/cssTokens.ts";
import { parseTokens } from "../src/tokens.ts";

const css = cssTokens(parseTokens(raw));

it("writes the light value of a colour", () => {
  expect(css).toContain("  --color-accent: #0071e3;\n");
});

it("names a colour in kebab case", () => {
  expect(css).toContain("  --color-on-accent: #ffffff;\n");
});

it("writes a see-through colour with its alpha", () => {
  expect(css).toContain("  --color-ink2: rgb(60 60 67 / 73%);\n");
});
