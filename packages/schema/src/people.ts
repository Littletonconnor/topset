// People Topset's developer names, one at a time or in a group such as family
// or testers. Anything given to chosen people, a feature or free access, is
// given to a target below, so there is one way to choose who gets it.
import { z } from "zod";
import { NamedPersonID } from "./ids.ts";

/** An email as typed or as Supabase signs it, in the one form both compare in. */
export const PersonEmail = z.string().trim().toLowerCase().pipe(z.email().max(254));

/** A group's name, such as "family" or "first-ten". */
export const GroupName = z
  .string()
  .regex(/^[a-z0-9]+(-[a-z0-9]+)*$/, "Expected a group name such as family or first-ten")
  .max(40);

export const EVERYONE = "everyone";
export const groupTarget = (group: string): string => `group:${group}`;
export const personTarget = (id: NamedPersonID): string => `person:${id}`;

/** Who something is given to: "everyone", "group:family" or "person:per_…". */
export const Target = z.union([
  z.literal(EVERYONE),
  z.templateLiteral(["group:", GroupName]),
  z.templateLiteral(["person:", NamedPersonID]),
]);

export type GroupName = z.infer<typeof GroupName>;
