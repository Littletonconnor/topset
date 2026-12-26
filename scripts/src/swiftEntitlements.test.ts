import { readFileSync } from "node:fs";
import { expect, test } from "vitest";
import { SIGNED_BUNDLES, SIGNING_SCRIPT, checkSignedEntitlements } from "./swiftEntitlements.ts";

const read = (path: string) => readFileSync(new URL(`../../${path}`, import.meta.url), "utf8");
const app = { file: "App.entitlements", call: 'adhoc_sign "$app" ' };
const script = [
  'group="<key>app-groups</key><array/>"',
  'adhoc_sign "$app/PlugIns/Share.appex" "$id.Share" "$group"',
  "sign_app() {",
  '  adhoc_sign "$app" "$id" \\',
  '  "$group',
  '  <key>sign-in</key><true/>"',
  "}",
  "<key>upload</key>",
].join("\n");

test("every bundle is signed for TestFlight with all its entitlements", () => {
  const signing = read(SIGNING_SCRIPT);
  for (const bundle of SIGNED_BUNDLES) {
    expect(checkSignedEntitlements(bundle, read(bundle.file), signing)).toEqual([]);
  }
});

test("an entitlement the script leaves out is named", () => {
  const entitlements = "<key>app-groups</key><array/><key>sign-in</key><true/><key>upload</key><true/>";
  expect(checkSignedEntitlements(app, entitlements, script).map((problem) => problem.message)).toEqual([
    "signs without upload, which App.entitlements has, so the feature fails in every TestFlight build. Add it to that bundle's adhoc_sign call.",
  ]);
});

test("a bundle the script never signs is named", () => {
  const watch = { file: "Watch.entitlements", call: 'adhoc_sign "$watch" ' };
  expect(checkSignedEntitlements(watch, "", script)).toHaveLength(1);
});
