// Stands in for the App Store. Apple's library reads these through its local
// testing environment, where nothing is signed; the server never accepts that
// environment, which appStore.test.ts checks.
import { Environment, SignedDataVerifier } from "@apple/app-store-server-library";
import { appStore } from "../src/services/appStore.ts";

export const BUNDLE_ID = "app.topset.Topset";
const environment = Environment.LOCAL_TESTING;

export const testAppStore = appStore(BUNDLE_ID, [new SignedDataVerifier([], false, environment, BUNDLE_ID)]);

const part = (value: unknown): string => Buffer.from(JSON.stringify(value)).toString("base64url");

/** Any facts in the shape of a JSON Web Signature. */
export const unsigned = (facts: Readonly<Record<string, unknown>>): string =>
  `${part({ alg: "none" })}.${part(facts)}.`;

type Facts = Readonly<Record<string, unknown>>;

/** A free first week of the yearly plan, as Apple writes a transaction. Times are given; the rest can be. */
export const transaction = (times: { signed: Date; expires: Date }, facts: Facts = {}): string =>
  unsigned({
    bundleId: BUNDLE_ID,
    environment,
    originalTransactionId: "2000000000000001",
    productId: "app.topset.Topset.yearly",
    offerType: 1,
    offerDiscountType: "FREE_TRIAL",
    signedDate: times.signed.getTime(),
    expiresDate: times.expires.getTime(),
    ...facts,
  });

export const renewal = (signed: Date, facts: Facts = {}): string =>
  unsigned({
    environment,
    originalTransactionId: "2000000000000001",
    autoRenewStatus: 1,
    signedDate: signed.getTime(),
    ...facts,
  });

export const notification = (notificationType: string, data: Facts): string =>
  unsigned({ notificationType, version: "2.0", data: { bundleId: BUNDLE_ID, environment, ...data } });
