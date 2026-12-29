// You › Your data › Delete all data, and You › Account › Delete account. Both
// remove rows outright rather than marking them deleted, because the lifter
// asked for the data to be gone. Only the lifter calls them, from the app.
import { and, eq, like } from "drizzle-orm";
import type { PgColumn, PgTable } from "drizzle-orm/pg-core";
import type { AthleteID } from "@topset/schema/ids.ts";
import { ROUTE_KEY_START } from "@topset/schema/kept.ts";
import { athletes } from "../db/athletes.ts";
import { automaticChallenges, automaticMonths } from "../db/automaticChallenges.ts";
import { challengePlays } from "../db/challengePlays.ts";
import { challengeResults } from "../db/challengeResults.ts";
import { challengeMembers, challengePlans, challenges } from "../db/challenges.ts";
import { changeEvents } from "../db/changes.ts";
import type { Database } from "../db/client.ts";
import { aiConnections } from "../db/connections.ts";
import { customExercises } from "../db/customExercises.ts";
import { feedback } from "../db/feedback.ts";
import { freeAccess } from "../db/freeAccess.ts";
import { featureTargets, namedPeople } from "../db/people.ts";
import { profilePhotos } from "../db/profilePhotos.ts";
import {
  cheers,
  friendBlocks,
  friendLinks,
  friendReports,
  friendRequests,
  friendSharing,
  friendships,
} from "../db/friends.ts";
import { goals, homeLayouts, insightEvents, insights, suppressions } from "../db/home.ts";
import { idempotencyKeys } from "../db/idempotency.ts";
import { dataSources, metrics } from "../db/metrics.ts";
import { keptFiles, keptItems } from "../db/kept.ts";
import { notes } from "../db/notes.ts";
import { programLinks, programPeople } from "../db/programPeople.ts";
import { programVersions, programs } from "../db/programs.ts";
import { proposals } from "../db/proposals.ts";
import { ranWith } from "../db/ranWith.ts";
import { linkPictures, workoutLinks } from "../db/sharedLinks.ts";
import { sessionOverrides } from "../db/sessionOverrides.ts";
import { sessionExercises, sessions, sets } from "../db/sessions.ts";
import { gyms, settings } from "../db/settings.ts";
import { subscriptions } from "../db/subscriptions.ts";
import { userIdForAthlete } from "./auth.ts";
import type { Caller, Deps } from "./caller.ts";
import { forgetCaller } from "./people.ts";

/** Removes a Supabase user and everything they are signed in to. Throws when Supabase refuses. */
export type SignInRemover = (userId: string) => Promise<void>;

/** The account's rows are deleted, but Supabase did not remove the sign-in. Sending the delete again retries it. */
export class SignInNotRemoved extends Error {
  constructor(cause: unknown) {
    super("Supabase did not remove the sign-in", { cause });
    this.name = "SignInNotRemoved";
  }
}

type Owned = PgTable & { readonly athleteId: PgColumn };

/**
 * The lifter's training record, children before their parents so no foreign
 * key is left pointing at a deleted row.
 */
export const TRAINING_TABLES: readonly Owned[] = [
  sets,
  sessionExercises,
  sessions,
  sessionOverrides,
  linkPictures,
  workoutLinks,
  programLinks,
  programPeople,
  programVersions,
  programs,
  proposals,
  changeEvents,
  notes,
  customExercises,
  metrics,
  insightEvents,
  insights,
  goals,
  suppressions,
  keptItems,
  idempotencyKeys,
];

/** What makes the account: kept by Delete all data, removed with the account, athletes last. */
export const ACCOUNT_TABLES: readonly Owned[] = [
  automaticMonths,
  automaticChallenges,
  challengeResults,
  challengePlays,
  challengePlans,
  challengeMembers,
  challenges,
  ranWith,
  cheers,
  friendRequests,
  friendships,
  friendBlocks,
  friendReports,
  friendLinks,
  friendSharing,
  featureTargets,
  freeAccess,
  namedPeople,
  profilePhotos,
  keptFiles,
  homeLayouts,
  dataSources,
  feedback,
  aiConnections,
  subscriptions,
  gyms,
  settings,
  athletes,
];

type Transaction = Parameters<Parameters<Database["transaction"]>[0]>[0];

/** One table at a time, in order: a child must go before its parent. */
async function deleteFrom(tx: Transaction, tables: readonly Owned[], athleteId: AthleteID): Promise<void> {
  await tables.reduce<Promise<unknown>>(
    async (previous, table) => previous.then(async () => tx.delete(table).where(eq(table.athleteId, athleteId))),
    Promise.resolve(),
  );
}

/**
 * Other lifters' rows that name this one: their friendship, asks to be friends, cheers on its
 * workouts, blocks and reports of it, and Ran with asks naming it.
 */
async function deleteMentions(tx: Transaction, athleteId: AthleteID): Promise<void> {
  await tx.delete(ranWith).where(eq(ranWith.friendId, athleteId));
  await tx.delete(friendRequests).where(eq(friendRequests.askedId, athleteId));
  await tx.delete(friendships).where(eq(friendships.friendId, athleteId));
  await tx.delete(cheers).where(eq(cheers.ownerId, athleteId));
  await tx.delete(friendBlocks).where(eq(friendBlocks.blockedId, athleteId));
  await tx.delete(friendReports).where(eq(friendReports.reportedId, athleteId));
}

/**
 * Deletes every workout, program, draft, change, note, report, metric and Home
 * card the caller has, with the routes of their runs. Their profile, settings,
 * gyms, profile photo and AI connections stay, so they log the next workout straight away and their AI stays connected.
 */
export async function deleteTrainingData(deps: Deps, caller: Caller): Promise<void> {
  await deps.db.transaction(async (tx) => {
    await deleteFrom(tx, TRAINING_TABLES, caller.athleteId);
    await tx
      .delete(keptFiles)
      .where(and(eq(keptFiles.athleteId, caller.athleteId), like(keptFiles.key, `${ROUTE_KEY_START}%`)));
  });
}

/**
 * Deletes the caller's account: every row Topset keeps for them, then their
 * Supabase sign-in, which ends every AI app's access too. The rows go first,
 * in one transaction, so a failure at Supabase leaves nothing of theirs behind
 * and sending it again only retries the sign-in (SignInNotRemoved). Without a remover (dev
 * sign-in) there is no sign-in to remove.
 */
export async function deleteAccount(deps: Deps, caller: Caller, removeSignIn?: SignInRemover): Promise<void> {
  await deps.db.transaction(async (tx) => {
    await deleteMentions(tx, caller.athleteId);
    await forgetCaller(tx, caller);
    await deleteFrom(tx, [...TRAINING_TABLES, ...ACCOUNT_TABLES], caller.athleteId);
  });
  const userId = userIdForAthlete(caller.athleteId);
  if (removeSignIn === undefined || userId === null) {
    return;
  }
  try {
    await removeSignIn(userId);
  } catch (error) {
    throw new SignInNotRemoved(error);
  }
}
