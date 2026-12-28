// Only Apple's signature counts: Apple's root is the real one, and facts
// nobody signed are refused however true they look.
import { X509Certificate } from "node:crypto";
import { describe, expect, it } from "vitest";
import { BUNDLE_ID, notification, renewal, testAppStore, transaction, unsigned } from "./appleSigned.ts";
import { APPLE_ROOT } from "../src/services/appleRoot.ts";
import { appStore } from "../src/services/appStore.ts";

const signed = new Date("2026-12-28T12:00:00Z");
const expires = new Date("2027-01-04T12:00:00Z");

describe("the App Store the server trusts", () => {
  const real = appStore(BUNDLE_ID);

  it("leads back to Apple's own root", () => {
    const root = new X509Certificate(Buffer.from(APPLE_ROOT, "base64"));
    expect(root.fingerprint256.replaceAll(":", "")).toBe(
      "63343ABFB89A6A03EBB57E9B3F5FA7BE7C4F5C756F3017B3A8C488C3653E9179",
    );
  });

  it.each(["LocalTesting", "Xcode", "Sandbox", "Production"])("refuses unsigned facts that say %s", async (claimed) => {
    const facts = { environment: claimed };
    expect(await real.purchase(transaction({ signed, expires }, facts))).toBeNull();
    expect(await real.renewal(renewal(signed, facts))).toBeNull();
    expect(
      await real.notice(notification("DID_RENEW", { ...facts, appAppleId: 6_846_258_646, bundleId: BUNDLE_ID })),
    ).toBeNull();
  });

  it("refuses text that isn't a signature at all", async () => {
    expect(await real.purchase("not.a.signature")).toBeNull();
  });
});

describe("what a purchase says", () => {
  it("reads a creator's code: free, the kind of offer and its name", async () => {
    const read = await testAppStore.purchase(
      transaction({ signed, expires }, { offerType: 3, offerIdentifier: "creators-3-months" }),
    );
    expect(read).toMatchObject({ plan: "yearly", free: true, offerType: 3, offerId: "creators-3-months" });
  });

  it("refuses another app's purchase, and a product Topset doesn't sell", async () => {
    expect(await testAppStore.purchase(transaction({ signed, expires }, { bundleId: "com.other" }))).toBeNull();
    expect(await testAppStore.purchase(transaction({ signed, expires }, { productId: "coins" }))).toBeNull();
  });

  it("reads Apple's test message as news about no subscription", async () => {
    expect(await testAppStore.notice(notification("TEST", {}))).toEqual({
      kind: "test",
      purchase: null,
      renewal: null,
    });
    expect(await testAppStore.notice(unsigned({ notificationType: "TEST" }))).toBeNull();
  });
});
