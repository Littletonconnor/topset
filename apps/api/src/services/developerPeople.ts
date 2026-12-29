// list_people and save_people: the developer names people by email or lifter
// id and puts them in groups. Reads and writes cross lifters, so each checks
// the caller is the developer itself, as well as calls.ts hiding the tools.
import { and, desc, eq, ilike, inArray, isNull, or } from "drizzle-orm";
import type { z } from "zod";
import type { AthleteID } from "@topset/schema/ids.ts";
import { NamedPersonID } from "@topset/schema/ids.ts";
import type {
  ListPeopleInput,
  ListPeopleOutput,
  NamedPerson,
  SavePeopleInput,
  SavePeopleOutput,
} from "@topset/schema/mcp/developerPeople.ts";
import { athletes } from "../db/athletes.ts";
import { namedPeople } from "../db/people.ts";
import type { Caller, Deps } from "./caller.ts";
import { peopleText } from "./display.ts";
import { failure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { newId } from "./ids.ts";
import { dropPersonTargets } from "./people.ts";
import { writeMeta } from "./rows.ts";

const FOUND_MAX = 20;

type SaveInput = z.output<typeof SavePeopleInput>;
type PersonRef = SaveInput["people"][number];
type Row = Pick<typeof namedPeople.$inferSelect, "id" | "email" | "lifterId" | "groups">;

/** Refuses anyone the server did not name as Topset's developer. */
export const notDeveloper = (caller: Caller): Failure | null =>
  caller.developer === true
    ? null
    : failure("not_owner", {
        message: "Only Topset's developer can use this.",
        fix: "Leave it out; this connection reads only the lifter's own training.",
      });

async function everyoneNamed(deps: Deps): Promise<NamedPerson[]> {
  const rows = await deps.db
    .select({ person: namedPeople, name: athletes.displayName })
    .from(namedPeople)
    .leftJoin(athletes, and(eq(athletes.id, namedPeople.lifterId), isNull(athletes.deletedAt)))
    .orderBy(namedPeople.createdAt, namedPeople.id);
  return rows.map(({ person, name }) => ({
    id: person.id,
    email: person.email,
    lifter_id: person.lifterId,
    name,
    groups: person.groups,
  }));
}

/** Lifters whose name holds the words, newest first. */
async function namedLike(deps: Deps, words: string) {
  const escaped = words.replaceAll(/[%_\\]/g, String.raw`\$&`);
  const rows = await deps.db
    .select({ id: athletes.id, name: athletes.displayName, at: athletes.createdAt })
    .from(athletes)
    .where(and(ilike(athletes.displayName, `%${escaped}%`), isNull(athletes.deletedAt)))
    .orderBy(desc(athletes.createdAt))
    .limit(FOUND_MAX);
  return rows.map(({ id, name, at }) => ({ lifter_id: id, name, joined_at: at.toISOString() }));
}

export async function listPeople(
  deps: Deps,
  caller: Caller,
  input: z.output<typeof ListPeopleInput>,
): Promise<z.input<typeof ListPeopleOutput> | Failure> {
  const refused = notDeveloper(caller);
  if (refused !== null) {
    return refused;
  }
  const [people, lifters] = await Promise.all([
    everyoneNamed(deps),
    input.find === undefined ? [] : namedLike(deps, input.find),
  ]);
  const joined = people.filter((person) => person.lifter_id !== null).length;
  const headline = people.length === 0 ? "Nobody named yet." : `${people.length} named, ${joined} joined.`;
  return { headline, people, lifters };
}

const isRef = (row: Row, ref: PersonRef): boolean => {
  if ("id" in ref) {
    return row.id === ref.id;
  }
  return "email" in ref ? row.email === ref.email : row.lifterId === ref.lifter_id;
};

const withGroups = (groups: readonly string[], input: SaveInput): string[] =>
  [...new Set([...groups, ...input.add_to])].filter((group) => !input.take_out_of.includes(group)).toSorted();

function emailsAndIds(refs: readonly PersonRef[]) {
  return {
    ids: refs.flatMap((ref) => ("id" in ref ? [ref.id] : [])),
    emails: refs.flatMap((ref) => ("email" in ref ? [ref.email] : [])),
    lifterIds: refs.flatMap((ref) => ("lifter_id" in ref ? [ref.lifter_id] : [])),
  };
}

async function namedAlready(tx: Pick<Deps["db"], "select">, refs: readonly PersonRef[]): Promise<Row[]> {
  const { ids, emails, lifterIds } = emailsAndIds(refs);
  return tx
    .select()
    .from(namedPeople)
    .where(
      or(inArray(namedPeople.id, ids), inArray(namedPeople.email, emails), inArray(namedPeople.lifterId, lifterIds)),
    )
    .for("update");
}

async function strangerAmong(deps: Deps, lifterIds: readonly AthleteID[]): Promise<Failure | null> {
  const rows = await deps.db
    .select({ id: athletes.id })
    .from(athletes)
    .where(and(inArray(athletes.id, [...lifterIds]), isNull(athletes.deletedAt)));
  const known = new Set(rows.map((row) => row.id));
  return lifterIds.every((id) => known.has(id))
    ? null
    : failure("not_found", {
        message: "No lifter has one of those lifter ids.",
        fix: "Look them up with list_people and find, or name them by email.",
      });
}

const nobodyNamed = (): Failure =>
  failure("not_found", {
    message: "One of those people hasn't been named.",
    fix: "Call list_people for the ids, or name them by email.",
  });

export async function savePeople(
  deps: Deps,
  caller: Caller,
  input: SaveInput,
): Promise<z.input<typeof SavePeopleOutput> | Failure> {
  const refused = notDeveloper(caller) ?? (await strangerAmong(deps, emailsAndIds(input.people).lifterIds));
  if (refused !== null) {
    return refused;
  }
  const saved = await deps.db.transaction(async (tx) => {
    const rows = await namedAlready(tx, input.people);
    const unnamed = input.people.filter((ref) => !rows.some((row) => isRef(row, ref)));
    if (unnamed.some((ref) => "id" in ref || input.forget)) {
      return null;
    }
    const ids = rows.map((row) => row.id);
    if (input.forget) {
      await tx.delete(namedPeople).where(inArray(namedPeople.id, ids));
      await dropPersonTargets(tx, ids);
      return ids;
    }
    const meta = writeMeta(caller, deps.now());
    await Promise.all(
      rows.map(async (row) =>
        tx
          .update(namedPeople)
          .set({ groups: withGroups(row.groups, input), updatedAt: meta.updatedAt, updatedBy: meta.updatedBy })
          .where(eq(namedPeople.id, row.id)),
      ),
    );
    const { emails, lifterIds } = emailsAndIds(unnamed);
    const fresh = [
      ...[...new Set(emails)].map((email) => ({ email, lifterId: null })),
      ...[...new Set(lifterIds)].map((lifterId) => ({ email: null, lifterId })),
    ].map((who) => Object.assign(who, meta, { id: newId("per", NamedPersonID), groups: withGroups([], input) }));
    if (fresh.length > 0) {
      await tx.insert(namedPeople).values(fresh);
    }
    return [...ids, ...fresh.map((row) => row.id)];
  });
  if (saved === null) {
    return nobodyNamed();
  }
  const people = (await everyoneNamed(deps)).filter((person) => saved.includes(person.id));
  const count = peopleText(saved.length);
  return { headline: input.forget ? `Forgot ${count}.` : `Saved ${count}.`, people };
}
