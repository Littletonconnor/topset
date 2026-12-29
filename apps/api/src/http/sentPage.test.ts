// The page behind a sent link: Get Topset carries the invite across the
// install, and without an install address the page opens the app instead.
import { createHash } from "node:crypto";
import { expect, it } from "vitest";
import { friendLinkPage } from "./friendLinkPage.ts";
import { sentPage } from "./sentPage.ts";

const FRIEND = friendLinkPage("sam Lee", "K7M2QX9V4T", "/images/friend-link.png");
const TESTFLIGHT = "https://testflight.apple.com/join/abcd1234";

it("sends someone new to install, with the invite to copy, and someone with Topset into it", () => {
  const { html } = sentPage(FRIEND, TESTFLIGHT);
  expect(html).toContain(
    `<a class="go" href="${TESTFLIGHT}" data-invite="https://mcp.gettopset.app/f/K7M2QX9V4T">Get Topset</a>`,
  );
  expect(html).toContain('Already have Topset? <a href="topset://friends/K7M2QX9V4T">Open it</a>');
  expect(html).toContain("<h1>Train with Sam</h1>");
  expect(html).not.toContain("Lee");
});

it("lets the browser run its own script and no other", () => {
  const { html, policy } = sentPage(FRIEND, TESTFLIGHT);
  const [, script = ""] = /<script>(.+)<\/script>/.exec(html) ?? [];
  const hash = createHash("sha256").update(script).digest("base64");
  expect(policy).toContain(`script-src 'sha256-${hash}'`);
  expect(policy).not.toContain("connect-src");
});

it("opens the app while there is nowhere to install it from", () => {
  const { html } = sentPage(FRIEND, undefined);
  expect(html).toContain('<a class="go" href="topset://friends/K7M2QX9V4T">Open in Topset</a>');
  expect(html).toContain("New to Topset? Ask Sam for it.");
  expect(html).not.toContain("<script>");
});
