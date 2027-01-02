// Features that can be turned on for chosen people from the server, with no
// app update. A new one is added here, off for everyone, and leaves once
// everyone has it for good.
import { z } from "zod";

export const FeatureName = z.enum(["paywall", "long_codes", "passkeys", "find_people"]);
export type FeatureName = z.infer<typeof FeatureName>;

/** What each one does once it is on, for the developer choosing who gets it. */
export const FEATURES: Readonly<Record<FeatureName, string>> = {
  paywall: "Training needs a trial, a plan or free access.",
  long_codes: "Emailed sign-in codes have 8 digits. Turn it on for everyone, together with Supabase's code length.",
  passkeys:
    "Someone who signs in by email can add a passkey and use Face ID. Turn it on once Supabase's passkeys are on.",
  find_people:
    "You shows how many lifters use Topset and lists them by first name and last initial, to add. Turning it on tells each one once, on Today, before their own name is listed.",
};

/** What the lifter's app reads: the features on for them, and whether it is too old. */
export const FeatureList = z.object({
  /** Plain names, so an app meeting one it doesn't know skips it. */
  features: z.array(z.string().min(1)),
  /** The oldest app build that still works well with this server; one older asks its lifter to update. */
  oldest_build: z.number().int().nonnegative().default(0),
});
export type FeatureList = z.infer<typeof FeatureList>;
