// The developer's tools for choosing who gets what: naming people and groups,
// and turning features on for them.
import { z } from "zod";
import { FeatureName } from "../features.ts";
import { AthleteID, NamedPersonID } from "../ids.ts";
import { GroupName, PersonEmail } from "../people.ts";
import { Instant } from "../primitives.ts";

const NamedPerson = z.object({
  id: NamedPersonID,
  /** null for someone named by lifter id. */
  email: z.string().nullable(),
  /** null until someone named by email first opens the app. */
  lifter_id: AthleteID.nullable(),
  /** The name on their profile; null until they have one. */
  name: z.string().nullable(),
  groups: z.array(GroupName),
});

export const ListPeopleInput = z.strictObject({
  find: z
    .string()
    .trim()
    .min(2)
    .max(80)
    .optional()
    .describe(
      "Part of a lifter's name, to find the lifter_id of someone already using Topset whose email you don't have.",
    ),
});

export const ListPeopleOutput = z.object({
  headline: z.string().min(1),
  people: z.array(NamedPerson),
  /** Lifters whose name matches find, newest first. Empty without find. */
  lifters: z.array(z.object({ lifter_id: AthleteID, name: z.string(), joined_at: Instant })),
});

const PersonRef = z
  .union([
    z.strictObject({ email: PersonEmail }),
    z.strictObject({ lifter_id: AthleteID }),
    z.strictObject({ id: NamedPersonID }),
  ])
  .describe("One person: the email they sign in with, a lifter_id, or the id of someone already named.");

export const SavePeopleInput = z.strictObject({
  people: z.array(PersonRef).min(1).max(100),
  add_to: z
    .array(GroupName)
    .max(10)
    .default([])
    .describe("Groups they join, such as family. A new name makes a group."),
  take_out_of: z.array(GroupName).max(10).default([]).describe("Groups they leave."),
  forget: z
    .boolean()
    .default(false)
    .describe("Removes them altogether, with everything turned on for them by name. Leave the groups out with it."),
});

export const SavePeopleOutput = z.object({
  headline: z.string().min(1),
  /** The people as they are now; empty when forgotten. */
  people: z.array(NamedPerson),
});

const FeatureState = z.object({
  feature: FeatureName,
  what: z.string().min(1),
  everyone: z.boolean(),
  /** Lifters in every 100 who have it, the same ones each time. */
  percent: z.number().int().min(0).max(100),
  groups: z.array(GroupName),
  people: z.array(NamedPersonID),
});

export const ListFeaturesInput = z.strictObject({});
export const ListFeaturesOutput = z.object({ headline: z.string().min(1), features: z.array(FeatureState) });

export const SetFeatureInput = z.strictObject({
  feature: FeatureName,
  everyone: z.boolean().default(false),
  percent: z
    .number()
    .int()
    .min(0)
    .max(100)
    .default(0)
    .describe("Turns it on for this many lifters in 100. Raising it keeps it on for those who had it."),
  groups: z.array(GroupName).max(20).default([]),
  people: z.array(NamedPersonID).max(100).default([]).describe("Ids from list_people or save_people."),
});
export const SetFeatureOutput = z.object({ headline: z.string().min(1), feature: FeatureState });

export type NamedPerson = z.infer<typeof NamedPerson>;
export type FeatureState = z.infer<typeof FeatureState>;
