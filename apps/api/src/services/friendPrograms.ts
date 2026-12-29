// A program sent to a friend: the links to it, what opening one shows, and
// running it together. Whoever starts from a link gets their own copy, so what
// travels is the plan alone: the sender's weights, maxes and notes stay with
// them, and an edit on either side stays there.
import { and, count, desc, eq, gt, isNull, ne, or } from "drizzle-orm";
import { PROGRAM_PEOPLE_MAX } from "@topset/schema/friendProgram.ts";
import type { SharedProgram } from "@topset/schema/friendProgram.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { programLinks, programPeople } from "../db/programPeople.ts";
import { programs } from "../db/programs.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { befriend, needsProfile, normalCode } from "./friendLinks.ts";
import { isBlockedBetween } from "./friendBlocks.ts";
import { openProgramLink } from "./friendProgramPlan.ts";
import type { ProgramLink } from "./friendProgramPlan.ts";
import { isTaken } from "./linkCodes.ts";
import { dropPictures } from "./linkPictures.ts";
import { localDate } from "./periods.ts";
import { writeMeta } from "./rows.ts";

const noLink = (): Failure =>
  failure("not_found", {
    message: "This program link isn't working any more.",
    fix: "Ask your friend to send the program again.",
  });

/** The group the sender runs it in: one they joined, or the one this link started. */
async function groupOf(deps: Deps, link: ProgramLink): Promise<string> {
  const [row] = await deps.db
    .select({ code: programPeople.groupCode })
    .from(programPeople)
    .where(and(eq(programPeople.athleteId, link.id), eq(programPeople.programId, link.programId)));
  return row?.code ?? link.code;
}

/** The caller's own copy in the group, whichever they started last. */
async function ownCopy(deps: Deps, caller: Caller, groupCode: string): Promise<ProgramID | null> {
  const [row] = await deps.db
    .select({ id: programs.id })
    .from(programPeople)
    .innerJoin(programs, and(eq(programs.athleteId, programPeople.athleteId), eq(programs.id, programPeople.programId)))
    .where(
      and(
        eq(programPeople.athleteId, caller.athleteId),
        eq(programPeople.groupCode, groupCode),
        isNull(programs.deletedAt),
      ),
    )
    .orderBy(desc(programs.createdAt));
  return row?.id ?? null;
}

/** Whether four people already run it. Someone who stopped, finished or deleted their copy makes room. */
async function isFull(deps: Deps, groupCode: string): Promise<boolean> {
  const today = localDate(deps.now(), "UTC");
  const [row] = await deps.db
    .select({ n: count() })
    .from(programPeople)
    .innerJoin(programs, and(eq(programs.athleteId, programPeople.athleteId), eq(programs.id, programPeople.programId)))
    .where(
      and(
        eq(programPeople.groupCode, groupCode),
        isNull(programs.deletedAt),
        // One that starts later runs behind the program before it, so it isn't active yet.
        or(eq(programs.status, "active"), and(ne(programs.status, "ended"), gt(programs.startedOn, today))),
      ),
    );
  return (row?.n ?? 0) >= PROGRAM_PEOPLE_MAX;
}

/** Makes a link to one of the caller's programs. The program itself may still be on its way up. */
export async function putProgramLink(
  deps: Deps,
  caller: Caller,
  link: { programId: ProgramID; code: string },
): Promise<Failure | null> {
  const unready = await needsProfile(deps, caller);
  if (unready !== null) {
    return unready;
  }
  const code = normalCode(link.code);
  const inUse = failure("not_allowed", { message: "This link is already in use.", fix: "Send the program again." });
  if (await isTaken(deps, caller, code)) {
    return inUse;
  }
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(programLinks)
    .values({ ...meta, code, programId: link.programId })
    .onConflictDoNothing();
  const [stored] = await deps.db.select().from(programLinks).where(eq(programLinks.code, code));
  if (stored?.athleteId !== caller.athleteId || stored.programId !== link.programId) {
    return inUse;
  }
  await deps.db
    .insert(programPeople)
    .values({ ...meta, programId: link.programId, groupCode: code })
    .onConflictDoNothing();
  return null;
}

/** Stops running the program with friends: the caller leaves everyone else's page, and their links stop working. */
export async function leaveProgramFriends(deps: Deps, caller: Caller, programId: ProgramID): Promise<void> {
  await dropPictures(deps, caller, { links: programLinks, which: eq(programLinks.programId, programId) });
  await deps.db.transaction(async (tx) => {
    await tx
      .delete(programLinks)
      .where(and(eq(programLinks.athleteId, caller.athleteId), eq(programLinks.programId, programId)));
    await tx
      .delete(programPeople)
      .where(and(eq(programPeople.athleteId, caller.athleteId), eq(programPeople.programId, programId)));
  });
}

/** What a link opens. A block hides it, unannounced. */
export async function getSharedProgram(deps: Deps, caller: Caller, code: string): Promise<SharedProgram | Failure> {
  const link = await openProgramLink(deps, code);
  if (link === null || (await isBlockedBetween(deps, caller, link.id))) {
    return noLink();
  }
  const group = await groupOf(deps, link);
  const isOwn = link.id === caller.athleteId;
  return {
    athlete_id: link.id,
    display_name: link.name,
    own_program_id: isOwn ? link.programId : await ownCopy(deps, caller, group),
    full: await isFull(deps, group),
    ...link.plan,
  };
}

/** Runs the caller's own copy together with the sender, and makes the two friends. Sending it again changes nothing. */
export async function joinSharedProgram(
  deps: Deps,
  caller: Caller,
  join: { code: string; programId: ProgramID },
): Promise<Failure | null> {
  const link = await openProgramLink(deps, join.code);
  if (link === null || (await isBlockedBetween(deps, caller, link.id))) {
    return noLink();
  }
  const groupCode = await groupOf(deps, link);
  if ((await ownCopy(deps, caller, groupCode)) !== join.programId && (await isFull(deps, groupCode))) {
    return failure("not_allowed", {
      message: `${PROGRAM_PEOPLE_MAX} people already run this program together.`,
      fix: "Send it to them from your own copy to start another group.",
    });
  }
  const friend = await befriend(deps, caller, link);
  if (isFailure(friend)) {
    return friend;
  }
  await deps.db
    .insert(programPeople)
    .values({ ...writeMeta(caller, deps.now()), programId: join.programId, groupCode })
    .onConflictDoNothing();
  return null;
}
