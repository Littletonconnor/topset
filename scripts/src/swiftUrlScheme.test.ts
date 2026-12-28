import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { APP_PLIST, checkUrlScheme } from "./swiftUrlScheme.ts";

const schemes = (name: string) =>
  `<key>CFBundleURLSchemes</key>\n<array>\n<string>${name}</string>\n</array>\n<key>Other</key><string>topset</string>`;

test("the app claims the scheme its web pages link to", () => {
  expect(checkUrlScheme(readFileSync(new URL(`../../${APP_PLIST}`, import.meta.url), "utf8"))).toEqual([]);
});

test("a plist that claims no scheme, or another, is named", () => {
  expect(checkUrlScheme("<dict/>")).toHaveLength(1);
  expect(checkUrlScheme(schemes("other"))).toHaveLength(1);
  expect(checkUrlScheme(schemes("topset"))).toEqual([]);
});
