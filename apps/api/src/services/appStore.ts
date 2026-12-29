// Reads what Apple signs about a subscription, and refuses anything Apple
// didn't sign for Topset. Apple's own library checks the signature, the
// certificates back to Apple's root, whether they were withdrawn, and the app.
// The one module that uses it.
import {
  Environment,
  SignedDataVerifier,
  VerificationException,
  VerificationStatus,
} from "@apple/app-store-server-library";
import { z } from "zod";
import type { MembershipPlan } from "@topset/schema/membership.ts";
import { APPLE_ROOT } from "./appleRoot.ts";

/** Topset's number in App Store Connect. */
const APP_ID = 6_846_258_646;

/** The products in App Store Connect. Anything else Apple signs for Topset gives no membership. */
const YEARLY = "app.topset.Topset.yearly";
const PRODUCTS = [YEARLY, "app.topset.Topset.monthly"] as const;

export interface Purchase {
  /** Apple's id for the subscription, the same through every renewal. */
  readonly originalId: string;
  readonly environment: string;
  readonly plan: MembershipPlan;
  readonly expiresAt: Date;
  readonly free: boolean;
  readonly offerType: number | null;
  readonly offerId: string | null;
  readonly revokedAt: Date | null;
  readonly signedAt: Date;
  /** The lifter's account, as the app named it to Apple when they subscribed: a UUID. */
  readonly account: string | null;
}

export interface Renewal {
  readonly originalId: string;
  readonly renews: boolean;
  readonly graceUntil: Date | null;
  readonly signedAt: Date;
}

/** One message from Apple. Null parts: a test, or news about something other than a subscription. */
export interface Notice {
  readonly kind: string;
  readonly purchase: Purchase | null;
  readonly renewal: Renewal | null;
}

/** Each answers null for anything Apple didn't sign for Topset, and throws when Apple can't be reached to check. */
export interface AppStore {
  readonly purchase: (signed: string) => Promise<Purchase | null>;
  readonly renewal: (signed: string) => Promise<Renewal | null>;
  readonly notice: (signed: string) => Promise<Notice | null>;
}

/** The App Store first, then the sandbox TestFlight and App Review buy in. */
function appleVerifiers(bundleId: string): readonly SignedDataVerifier[] {
  const root = [Buffer.from(APPLE_ROOT, "base64")];
  return [
    new SignedDataVerifier(root, true, Environment.PRODUCTION, bundleId, APP_ID),
    new SignedDataVerifier(root, true, Environment.SANDBOX, bundleId),
  ];
}

/** The verifier's answer is no: not signed by Apple, or not for this app or environment. */
class Refused extends Error {}

type Read<Decoded> = (verifier: SignedDataVerifier) => Promise<Decoded>;

/** Reads with one verifier. When Apple's certificate check doesn't answer, the signature is neither good nor bad yet, so that error stands. */
async function readOrRefuse<Decoded>(verifier: SignedDataVerifier, read: Read<Decoded>): Promise<Decoded> {
  try {
    return await read(verifier);
  } catch (error) {
    const refused =
      error instanceof VerificationException && error.status !== VerificationStatus.RETRYABLE_VERIFICATION_FAILURE;
    throw refused ? new Refused("Not signed by Apple for Topset", { cause: error }) : error;
  }
}

/** What the first verifier that accepts it reads; null when none does. */
async function readWith<Decoded>(
  [verifier, ...others]: readonly SignedDataVerifier[],
  read: Read<Decoded>,
): Promise<Decoded | null> {
  if (verifier === undefined) {
    return null;
  }
  try {
    return await readOrRefuse(verifier, read);
  } catch (error) {
    if (!(error instanceof Refused)) {
      throw error;
    }
    return readWith(others, read);
  }
}

/** Milliseconds, as Apple writes a time. */
const When = z.number().transform((ms) => new Date(ms));

/** The parts of a transaction Topset keeps. Its price and storefront are left unread. */
const SignedPurchase = z
  .object({
    originalTransactionId: z.string(),
    productId: z.enum(PRODUCTS),
    environment: z.string(),
    expiresDate: When,
    signedDate: When,
    offerDiscountType: z.string().nullable().default(null),
    offerType: z.number().int().nullable().default(null),
    offerIdentifier: z.string().nullable().default(null),
    revocationDate: When.nullable().default(null),
    appAccountToken: z.guid().nullable().default(null),
  })
  .transform((signed): Purchase => ({
    originalId: signed.originalTransactionId,
    environment: signed.environment,
    plan: signed.productId === YEARLY ? "yearly" : "monthly",
    expiresAt: signed.expiresDate,
    free: signed.offerDiscountType === "FREE_TRIAL",
    offerType: signed.offerType,
    offerId: signed.offerIdentifier,
    revokedAt: signed.revocationDate,
    signedAt: signed.signedDate,
    account: signed.appAccountToken,
  }));

const SignedRenewal = z
  .object({
    originalTransactionId: z.string(),
    autoRenewStatus: z.number(),
    gracePeriodExpiresDate: When.nullable().default(null),
    signedDate: When,
  })
  .transform((signed): Renewal => ({
    originalId: signed.originalTransactionId,
    renews: signed.autoRenewStatus === 1,
    graceUntil: signed.gracePeriodExpiresDate,
    signedAt: signed.signedDate,
  }));

/**
 * Reads Apple's signed facts for one app. Tests pass verifiers for Apple's
 * local testing environment, which is never accepted here by default because
 * nothing in it is signed.
 */
export function appStore(bundleId: string, verifiers = appleVerifiers(bundleId)): AppStore {
  const purchase = async (signed: string) =>
    SignedPurchase.safeParse(await readWith(verifiers, async (verifier) => verifier.verifyAndDecodeTransaction(signed)))
      .data ?? null;
  const renewal = async (signed: string) =>
    SignedRenewal.safeParse(await readWith(verifiers, async (verifier) => verifier.verifyAndDecodeRenewalInfo(signed)))
      .data ?? null;
  const notice = async (signed: string): Promise<Notice | null> => {
    const read = await readWith(verifiers, async (verifier) => verifier.verifyAndDecodeNotification(signed));
    if (read === null) {
      return null;
    }
    const { signedTransactionInfo, signedRenewalInfo } = read.data ?? {};
    return {
      kind: (read.notificationType ?? "unknown").toLowerCase(),
      purchase: signedTransactionInfo === undefined ? null : await purchase(signedTransactionInfo),
      renewal: signedRenewalInfo === undefined ? null : await renewal(signedRenewalInfo),
    };
  };
  return { purchase, renewal, notice };
}
