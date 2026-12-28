// Features that can be turned on for chosen people from the server, with no
// app update. A new one is added here, off for everyone, and leaves once
// everyone has it for good.
import { z } from "zod";

export const FeatureName = z.enum(["paywall"]);
export type FeatureName = z.infer<typeof FeatureName>;

/** What each one does once it is on, for the developer choosing who gets it. */
export const FEATURES: Readonly<Record<FeatureName, string>> = {
  paywall: "Training needs a trial, a plan or free access.",
};

/** The features on for the lifter asking. Plain names, so an app meeting one it doesn't know skips it. */
export const FeatureList = z.object({ features: z.array(z.string().min(1)) });
export type FeatureList = z.infer<typeof FeatureList>;
