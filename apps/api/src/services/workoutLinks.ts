// A finished workout, or one PR from it, sent as a link. The phone writes the
// page's words, with the weights already left out when the lifter hides them,
// so the page shows what they saw when they sent it and nothing more.
import { and, eq, isNull, ne } from "drizzle-orm";
import type { WorkoutLinkLine, WorkoutLinkSpec } from "@topset/schema/sharedLinks.ts";
import { athletes } from "../db/athletes.ts";
import { friendLinks } from "../db/friends.ts";
import { programLinks } from "../db/programPeople.ts";
import { sessions } from "../db/sessions.ts";
import { linkPictures, workoutLinks } from "../db/sharedLinks.ts";
import type { Caller, Deps } from "./caller.ts";
import { failure, isFailure } from "./failures.ts";
import type { Failure } from "./failures.ts";
import { needsProfile, normalCode } from "./friendLinks.ts";
import { readJpeg } from "./jpeg.ts";
import { storePicture } from "./linkPictures.ts";
import { writeMeta } from "./rows.ts";

/** What a working link's page shows. */
export interface WorkoutLink {
  readonly code: string;
  /** The sender's full name; the page shows the first. */
  readonly sender: string;
  readonly kind: WorkoutLinkSpec["kind"];
  readonly name: string;
  readonly detail: string | null;
  readonly lines: readonly WorkoutLinkLine[];
}

/** Whether someone else's link or picture already has this code. */
async function isTaken(deps: Deps, caller: Caller, code: string): Promise<boolean> {
  const others = await Promise.all(
    [workoutLinks, linkPictures, friendLinks, programLinks].map(async (table) =>
      deps.db
        .select({ code: table.code })
        .from(table)
        .where(and(eq(table.code, code), ne(table.athleteId, caller.athleteId))),
    ),
  );
  return others.some((rows) => rows.length > 0);
}

/** Makes a link to one of the caller's workouts. The workout itself may still be on its way up. */
export async function putWorkoutLink(
  deps: Deps,
  caller: Caller,
  link: { code: string; spec: WorkoutLinkSpec },
): Promise<Failure | null> {
  const picture = readJpeg(link.spec);
  if (isFailure(picture)) {
    return picture;
  }
  const unready = await needsProfile(deps, caller);
  if (unready !== null) {
    return unready;
  }
  const { code, spec } = link;
  const { session_id: sessionId, kind, name, detail, lines } = spec;
  if (await isTaken(deps, caller, code)) {
    return failure("not_allowed", { message: "This link is already in use.", fix: "Send the workout again." });
  }
  // The picture first: once the page answers, Messages asks for both.
  await storePicture(deps, caller, { code, picture });
  const meta = writeMeta(caller, deps.now());
  const words = { sessionId, kind, name, detail, lines };
  await deps.db
    .insert(workoutLinks)
    .values({ ...meta, code, ...words })
    .onConflictDoUpdate({
      target: [workoutLinks.athleteId, workoutLinks.code],
      // Sent again, the words follow the picture, so weights hidden since are gone from both.
      set: { ...words, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
  return null;
}

/** The workout a link names, or null once its sender deleted the workout or left. */
export async function openWorkoutLink(deps: Deps, code: string): Promise<WorkoutLink | null> {
  const [row] = await deps.db
    .select({
      code: workoutLinks.code,
      sender: athletes.displayName,
      kind: workoutLinks.kind,
      name: workoutLinks.name,
      detail: workoutLinks.detail,
      lines: workoutLinks.lines,
      workoutDeletedAt: sessions.deletedAt,
    })
    .from(workoutLinks)
    .innerJoin(athletes, eq(athletes.id, workoutLinks.athleteId))
    .leftJoin(sessions, and(eq(sessions.athleteId, workoutLinks.athleteId), eq(sessions.id, workoutLinks.sessionId)))
    .where(and(eq(workoutLinks.code, normalCode(code)), isNull(athletes.deletedAt)));
  if (row === undefined || row.workoutDeletedAt !== null) {
    return null;
  }
  const { workoutDeletedAt: _, ...link } = row;
  return link;
}
