// Who a lifter is to Topset's developer: the groups they were put in and the
// name they were given, as the targets a feature or free access is given to.
// The one way to choose people, so everything that does asks targetsOf.
import { and, eq, inArray, isNull, or } from "drizzle-orm";
import type { SQL } from "drizzle-orm";
import type { NamedPersonID } from "@topset/schema/ids.ts";
import { EVERYONE, groupTarget, personTarget } from "@topset/schema/people.ts";
import { freeAccess } from "../db/freeAccess.ts";
import { earlyAccess } from "../db/earlyAccess.ts";
import { featureTargets, namedPeople } from "../db/people.ts";
import type { Caller, Deps } from "./caller.ts";

/** The rows that name the caller: tied to them already, or waiting for their email. */
function namesCaller(caller: Caller): SQL | undefined {
  const tied = eq(namedPeople.lifterId, caller.athleteId);
  return caller.email === undefined
    ? tied
    : or(tied, and(isNull(namedPeople.lifterId), eq(namedPeople.email, caller.email)));
}

/**
 * Every target the caller is one of: "everyone", their groups, and themselves by name. Someone named by
 * email is tied to their account here, the first time they are met, so changing their email later keeps it.
 */
export async function targetsOf(deps: Deps, caller: Caller): Promise<string[]> {
  const rows = await deps.db.select().from(namedPeople).where(namesCaller(caller));
  const waiting = rows.find((row) => row.lifterId === null);
  if (waiting !== undefined && rows.length === 1) {
    // Two requests can meet them at once: the second finds the row tied and changes nothing.
    await deps.db
      .update(namedPeople)
      .set({ lifterId: caller.athleteId })
      .where(and(eq(namedPeople.id, waiting.id), isNull(namedPeople.lifterId)));
  }
  const groups = new Set(rows.flatMap((row) => row.groups));
  return [EVERYONE, ...[...groups].map(groupTarget), ...rows.map((row) => personTarget(row.id))];
}

type Transaction = Pick<Deps["db"], "delete">;

/** Turns off everything turned on for these people by name, and takes back what they were given free. */
export async function dropPersonTargets(tx: Transaction, ids: readonly NamedPersonID[]): Promise<void> {
  if (ids.length > 0) {
    const targets = ids.map(personTarget);
    await tx.delete(featureTargets).where(inArray(featureTargets.target, targets));
    await tx.delete(freeAccess).where(inArray(freeAccess.target, targets));
  }
}

/** Forgets the caller was ever named, for Delete account. Their email goes too, invited or left on the website. */
export async function forgetCaller(tx: Transaction, caller: Caller): Promise<void> {
  const gone = await tx.delete(namedPeople).where(namesCaller(caller)).returning({ id: namedPeople.id });
  if (caller.email !== undefined) {
    await tx.delete(earlyAccess).where(eq(earlyAccess.email, caller.email));
  }
  await dropPersonTargets(
    tx,
    gone.map((row) => row.id),
  );
}
