// The app's REST routes under /v1, as data: the OpenAPI document's paths are
// generated from this table, and so the Swift client's operations. The API's
// route sweep fails when a route here is not served. Bodies and responses name
// schemas in contract.ts, so each becomes a named Swift type.
import { z } from "zod";
import { Proposal, ProposalListQuery } from "./audit.ts";
import { Session } from "./log.ts";
import { DateWindow, LocalDate } from "./primitives.ts";
import { CHALLENGE_ROUTES } from "./challengeRoutes.ts";
import { RAN_WITH_ROUTES } from "./ranWithRoutes.ts";
import { FRIEND_PHOTO_ROUTES } from "./friendPhotoRoutes.ts";
import { FRIEND_BLOCK_ROUTES } from "./friendBlockRoutes.ts";
import { FRIEND_REQUEST_ROUTES } from "./friendRequestRoutes.ts";
import { FRIEND_PROGRAM_ROUTES } from "./friendProgramRoutes.ts";
import { SHARED_LINK_ROUTES } from "./sharedLinkRoutes.ts";
import { FEATURE_ROUTES } from "./featureRoutes.ts";
import { FRIEND_ROUTES } from "./friendRoutes.ts";
import { HOME_ROUTES } from "./homeRoutes.ts";
import { KEPT_ROUTES } from "./keptRoutes.ts";
import { LATEST_ROUTES } from "./latestRoutes.ts";
import { MEMBERSHIP_ROUTES } from "./membershipRoutes.ts";
import { PROFILE_ROUTES } from "./profileRoutes.ts";
import { SESSION_CHANGE_ROUTES } from "./sessionChangeRoutes.ts";
import { SyncMarker } from "./sessionChanges.ts";
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";
import { SYNC_ROUTES } from "./syncRoutes.ts";

/** Every non-2xx answer from a route: a stable code and, usually, a sentence for the lifter. */
export const HttpError = z.object({ error: z.string(), message: z.string().optional() });
/**
 * One window of workouts. `earlier` is the date of the newest workout before
 * the window, or null when there is none, so a phone restoring an account
 * pages back through history without asking for empty windows.
 */
export const SessionList = z.object({
  sessions: z.array(Session),
  earlier: LocalDate.nullable(),
  /** Where listSessionChanges goes on from, so a phone reading everything back hears what changes meanwhile. */
  marker: SyncMarker,
});
/**
 * What the phone last knew the server to hold, so two phones on one workout
 * never save over each other: the stored `rev` it last saw, "none" when it
 * believes the workout isn't stored yet, or "any" to replace whatever is there.
 * Left out by apps from before 26 Dec 2026, which replace and get a bare 204.
 */
export const SessionBase = z.object({
  base_rev: z
    .string()
    .regex(/^(?:any|none|\d{1,9})$/)
    .optional(),
});
/** The workout's `rev` as stored, to send as `base_rev` with the next change. */
export const SessionSaved = z.object({ rev: z.number().int().min(0) });
export const ProposalList = z.object({ proposals: z.array(Proposal) });

/** Accepting or rejecting fails the way a tool call does, with a ToolError saying what to do next. */
const decided: Record<number, RouteResponse> = {
  400: { description: "The request or the draft's changes are invalid.", body: "ToolError" },
  403: { description: "Only the lifter decides drafts, in the app.", body: "HttpError" },
  404: { description: "No such proposal for this lifter.", body: "ToolError" },
  409: { description: "The draft is no longer pending, or its program changed since.", body: "ToolError" },
  ...signedOut,
};

export const ROUTES: readonly Route[] = [
  {
    operationId: "getMe",
    method: "get",
    path: "/v1/me",
    summary: "The signed-in lifter.",
    responses: {
      200: { description: "The lifter.", body: "Athlete" },
      404: { description: "No lifter record yet.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "listSessions",
    method: "get",
    path: "/v1/sessions",
    summary: "Sessions between two local dates, inclusive.",
    query: DateWindow,
    responses: {
      200: { description: "The sessions, oldest first.", body: "SessionList" },
      400: { description: "from and to are not local dates.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "getSession",
    method: "get",
    path: "/v1/sessions/{id}",
    summary: "One session.",
    pathParams: { id: "SessionID" },
    responses: {
      200: { description: "The session.", body: "Session" },
      404: { description: "No such session for this lifter.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "putSession",
    method: "put",
    path: "/v1/sessions/{id}",
    summary: "Creates or replaces a whole session. Idempotent, so the outbox can resend.",
    pathParams: { id: "SessionID" },
    query: SessionBase,
    body: "Session",
    responses: {
      200: { description: "Stored, for a request that named base_rev.", body: "SessionSaved" },
      204: { description: "Stored." },
      400: { description: "Not a whole Session, or its id differs from the path.", body: "HttpError" },
      409: { description: "An exercise or set id already belongs to another session.", body: "HttpError" },
      412: {
        description: "Changed since base_rev: read it, put both sets of changes together and send again.",
        body: "HttpError",
      },
      ...signedOut,
    },
  },
  {
    operationId: "deleteSession",
    method: "delete",
    path: "/v1/sessions/{id}",
    summary: "Deletes a session.",
    pathParams: { id: "SessionID" },
    responses: {
      204: { description: "Deleted." },
      404: { description: "No such session; the app counts it as deleted.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "saveMetrics",
    method: "post",
    path: "/v1/metrics",
    summary: "Adds or replaces body metrics from one source, matched by external id. Idempotent.",
    body: "MetricBatch",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a MetricBatch.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "listProposals",
    method: "get",
    path: "/v1/proposals",
    summary: "AI drafts for the lifter to review, pending ones by default.",
    query: ProposalListQuery,
    responses: {
      200: { description: "The proposals, newest first.", body: "ProposalList" },
      400: { description: "status is not a proposal status or all.", body: "HttpError" },
      403: { description: "Only the lifter reviews drafts, in the app.", body: "HttpError" },
      ...signedOut,
    },
  },
  {
    operationId: "acceptProposal",
    method: "post",
    path: "/v1/proposals/{id}/accept",
    summary: "Accepts a pending draft, which applies its changes, under the ids the phone already gave them.",
    pathParams: { id: "ProposalID" },
    body: "ProposalAcceptance",
    responses: {
      200: { description: "The proposal, now accepted.", body: "Proposal" },
      ...decided,
    },
  },
  {
    operationId: "rejectProposal",
    method: "post",
    path: "/v1/proposals/{id}/reject",
    summary: "Rejects a pending draft, with an optional note the AI reads.",
    pathParams: { id: "ProposalID" },
    body: "ProposalRejection",
    responses: {
      200: { description: "The proposal, now rejected.", body: "Proposal" },
      ...decided,
    },
  },
  ...LATEST_ROUTES,
  ...FEATURE_ROUTES,
  ...SYNC_ROUTES,
  ...FRIEND_PROGRAM_ROUTES,
  ...PROFILE_ROUTES,
  ...HOME_ROUTES,
  ...SESSION_CHANGE_ROUTES,
  ...KEPT_ROUTES,
  ...MEMBERSHIP_ROUTES,
  ...CHALLENGE_ROUTES,
  ...RAN_WITH_ROUTES,
  ...FRIEND_ROUTES,
  ...FRIEND_PHOTO_ROUTES,
  ...FRIEND_BLOCK_ROUTES,
  ...FRIEND_REQUEST_ROUTES,
  ...SHARED_LINK_ROUTES,
];
