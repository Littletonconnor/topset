// The developer's tools for who trains without paying: family for good, a
// tester for three months, or everyone who joined before a day.
import { z } from "zod";
import { NamedPersonID } from "../ids.ts";
import { GroupName } from "../people.ts";
import { Instant } from "../primitives.ts";

const FreeAccess = z.object({
  /** A group, a person, or everyone who joined before a time: one of the three. */
  group: GroupName.nullable(),
  person: NamedPersonID.nullable(),
  joined_before: Instant.nullable(),
  /** null has no end. */
  months: z.number().int().nullable(),
  given_at: Instant,
});

export const ListFreeAccessInput = z.strictObject({});
export const ListFreeAccessOutput = z.object({ headline: z.string().min(1), free: z.array(FreeAccess) });

export const SetFreeAccessInput = z
  .strictObject({
    groups: z.array(GroupName).max(20).default([]),
    people: z.array(NamedPersonID).max(100).default([]).describe("Ids from list_people or save_people."),
    joined_before: Instant.optional().describe(
      "Everyone who joined before this time, such as the first lifters at launch. One such rule at a time; with stop, any time takes it back.",
    ),
    months: z
      .number()
      .int()
      .min(1)
      .max(36)
      .nullable()
      .optional()
      .describe(
        "Free months, counted from the day it was given or the day they joined, whichever is later. Raise it to give more while it runs; given again once it has run out, it starts afresh. null has no end.",
      ),
    stop: z.boolean().default(false).describe("Takes free access back from them. Leave months out with it."),
  })
  .refine((input) => input.groups.length + input.people.length > 0 || input.joined_before !== undefined, {
    error: "Name a group, a person or a joined_before time",
  })
  .refine((input) => input.stop !== (input.months !== undefined), {
    error: "Send months, or stop, and not both",
  });
export const SetFreeAccessOutput = ListFreeAccessOutput;

export type FreeAccess = z.infer<typeof FreeAccess>;
