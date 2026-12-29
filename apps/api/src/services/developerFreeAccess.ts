// list_free_access and set_free_access: the developer says who trains without
// paying. Each checks the caller is the developer, as developerPeople.ts does.
import { inArray, sql } from "drizzle-orm";
import type { z } from "zod";
import { NamedPersonID } from "@topset/schema/ids.ts";
import type {
  FreeAccess,
  ListFreeAccessOutput,
  SetFreeAccessInput,
  SetFreeAccessOutput,
} from "@topset/schema/mcp/freeAccess.ts";
import { EVERYONE, groupTarget, personTarget } from "@topset/schema/people.ts";
import { freeAccess } from "../db/freeAccess.ts";
import type { Caller, Deps } from "./caller.ts";
import { notDeveloper } from "./developerPeople.ts";
import { peopleText } from "./display.ts";
import type { Failure } from "./failures.ts";
import { refusedAudience } from "./features.ts";
import { instantOrNull, writeMeta } from "./rows.ts";

type Row = typeof freeAccess.$inferSelect;
type Listed = z.input<typeof ListFreeAccessOutput>;

const nameAfter = (row: Row, prefix: string): string | null =>
  row.target.startsWith(prefix) ? row.target.slice(prefix.length) : null;

function shown(row: Row): FreeAccess {
  const person = nameAfter(row, "person:");
  return {
    group: nameAfter(row, "group:"),
    person: person === null ? null : NamedPersonID.parse(person),
    joined_before: instantOrNull(row.joinedBefore),
    months: row.months,
    given_at: row.createdAt.toISOString(),
  };
}

async function everyoneFree(deps: Deps): Promise<Listed> {
  const rows = await deps.db.select().from(freeAccess).orderBy(freeAccess.createdAt, freeAccess.target);
  const free = rows.map((row) => shown(row));
  const people = free.filter(({ person }) => person !== null).length;
  const parts = [
    ...free.flatMap(({ group }) => (group === null ? [] : [group])),
    ...(people === 0 ? [] : [peopleText(people)]),
    ...free.flatMap(({ joined_before }) =>
      joined_before === null ? [] : [`everyone who joined before ${joined_before.slice(0, 10)}`],
    ),
  ];
  return { headline: parts.length === 0 ? "Nobody trains free." : `Free for ${parts.join(", ")}.`, free };
}

export async function listFreeAccess(deps: Deps, caller: Caller): Promise<Listed | Failure> {
  return notDeveloper(caller) ?? everyoneFree(deps);
}

/** Gives or takes back free access for those named, and leaves everyone else's as it is. */
export async function setFreeAccess(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof SetFreeAccessInput>,
): Promise<z.input<typeof SetFreeAccessOutput> | Failure> {
  const { groups, people, joined_before, months = null, stop } = input;
  // Taking it back works for a group that has since emptied.
  const refused = stop ? notDeveloper(caller) : await refusedAudience(deps, caller, { groups, people });
  if (refused !== null) {
    return refused;
  }
  const targets = [...new Set([...groups.map(groupTarget), ...people.map(personTarget)])];
  const chosen = joined_before === undefined ? targets : [...targets, EVERYONE];
  if (stop) {
    await deps.db.delete(freeAccess).where(inArray(freeAccess.target, chosen));
    return everyoneFree(deps);
  }
  const now = deps.now();
  const joinedBefore = joined_before === undefined ? null : new Date(joined_before);
  await deps.db
    .insert(freeAccess)
    .values(
      chosen.map((target) =>
        Object.assign(writeMeta(caller, now), {
          target,
          months,
          joinedBefore: target === EVERYONE ? joinedBefore : null,
        }),
      ),
    )
    // The day it was given stays while it runs, so six months in place of three adds three. Once it has
    // run out, giving it again starts it afresh.
    .onConflictDoUpdate({
      target: freeAccess.target,
      set: {
        months,
        createdAt: sql`case when ${freeAccess.createdAt} + make_interval(months => ${freeAccess.months}) <= excluded.created_at
          then excluded.created_at else ${freeAccess.createdAt} end`,
        joinedBefore: sql`excluded.joined_before`,
        updatedAt: now,
        updatedBy: caller.actor,
      },
    });
  return everyoneFree(deps);
}
