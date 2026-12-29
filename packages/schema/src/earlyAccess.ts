// What gettopset.app sends when someone leaves their email for the day Topset
// is out. Anyone may send it: nobody has an account yet.
import { z } from "zod";
import { PersonEmail } from "./people.ts";

/** The link that brought someone to the page, from its ?from=. Topset's profile on each network carries its own. */
export const JoinedFrom = z.enum(["instagram", "tiktok", "youtube", "x", "reddit"]);

/** POST /early-access. A link nobody at Topset made counts as none, and still lets its visitor join. */
export const JoinEarlyAccess = z.object({
  email: PersonEmail,
  from: z
    .unknown()
    .optional()
    .transform((link) => JoinedFrom.safeParse(link).data ?? null),
});

export type JoinedFrom = z.infer<typeof JoinedFrom>;
export type JoinEarlyAccess = z.infer<typeof JoinEarlyAccess>;
