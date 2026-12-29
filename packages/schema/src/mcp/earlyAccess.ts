// list_early_access: who asked on gettopset.app to hear the day Topset is out,
// and how many came from each network, for Topset's developer and their AI.
import { z } from "zod";
import { JoinedFrom } from "../earlyAccess.ts";
import { Instant } from "../primitives.ts";
import { readEnvelope } from "./envelope.ts";

export const ListEarlyAccessInput = z.strictObject({
  /** Only people who joined after this time: pass the joined_at of the newest one you have seen. */
  since: Instant.optional(),
  limit: z.number().int().min(1).max(500).default(100),
  /** Longer than other tools' page tokens, because a place in this list is an email address. */
  cursor: z
    .string()
    .min(1)
    .max(500)
    .optional()
    .describe("next_cursor from the previous page. Leave out for the first page."),
});

export const ListEarlyAccessOutput = z.object({
  ...readEnvelope,
  /** Everyone on the list, whatever since and limit leave out. */
  total: z.number().int().nonnegative(),
  /** That total by the link that brought them, most first. Null came by no link of Topset's. */
  by_source: z.array(z.object({ from: JoinedFrom.nullable(), people: z.number().int().positive() })),
  /** Newest first. */
  people: z.array(z.object({ email: z.email(), from: JoinedFrom.nullable(), joined_at: Instant })),
});
