// The routes that keep the lifter's profile, settings, gyms, AI connections and
// the AI's reports in step between the phone and the API, so an AI reads the week, limits, gym
// and progression rule the lifter set in the app. Part of the ROUTES table in
// routes.ts.
import { z } from "zod";
import { Gym } from "./athlete.ts";
import { AiConnection } from "./audit.ts";
import { SavedReport, SavedReportQuery } from "./notes.ts";
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

export const GymList = z.object({ gyms: z.array(Gym) });
export const ConnectionList = z.object({ connections: z.array(AiConnection) });
export const SavedReportList = z.object({ reports: z.array(SavedReport) });

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const PROFILE_ROUTES: readonly Route[] = [
  {
    operationId: "listReports",
    method: "get",
    path: "/v1/reports",
    summary: "The AI's saved check-ins and block reviews, oldest first, so Home and Program › Reports show them.",
    query: SavedReportQuery,
    responses: {
      200: { description: "The reports.", body: "SavedReportList" },
      400: { description: "since is not an instant.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putMe",
    method: "put",
    path: "/v1/me",
    summary: "Creates or replaces the signed-in lifter's profile. Idempotent, so the outbox can resend.",
    body: "AthleteProfile",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole AthleteProfile.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteMe",
    method: "delete",
    path: "/v1/me",
    summary:
      "Deletes the lifter's account: everything Topset keeps for them, every AI connection, and their sign-in. " +
      "Idempotent, so the app can send it again.",
    responses: {
      204: { description: "Deleted." },
      502: {
        description: "Their data is deleted, but the sign-in could not be removed yet. Send it again.",
        body: "HttpError",
      },
      ...lifterOnly,
    },
  },
  {
    operationId: "revokeAppleSignIn",
    method: "post",
    path: "/v1/me/apple-revoke",
    summary:
      "Ends Topset's Sign in with Apple grant, sent just before deleteMe by a lifter who signed in with Apple. " +
      "A refusal never blocks deleting the account.",
    body: "AppleRevoke",
    responses: {
      204: { description: "Revoked, or the server has no Apple key to revoke with." },
      400: { description: "Not an AppleRevoke.", body: "HttpError" },
      502: { description: "Apple refused the code. Delete the account anyway.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteMyData",
    method: "delete",
    path: "/v1/me/data",
    summary:
      "Deletes every workout, program, draft, note, report, metric and Home card. The account, settings, gyms " +
      "and AI connections stay. Idempotent.",
    responses: { 204: { description: "Deleted." }, ...lifterOnly },
  },
  {
    operationId: "getSettings",
    method: "get",
    path: "/v1/settings",
    summary: "The lifter's settings.",
    responses: {
      200: { description: "The settings.", body: "Settings" },
      404: { description: "The phone hasn't sent settings yet; AIs see the defaults.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putSettings",
    method: "put",
    path: "/v1/settings",
    summary: "Creates or replaces the lifter's settings. Idempotent.",
    body: "SettingsSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole SettingsSpec.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "listGyms",
    method: "get",
    path: "/v1/gyms",
    summary: "The lifter's gyms, the default first.",
    responses: { 200: { description: "The gyms.", body: "GymList" }, ...lifterOnly },
  },
  {
    operationId: "putGym",
    method: "put",
    path: "/v1/gyms/{id}",
    summary: "Creates or replaces a gym. Making it the default makes every other gym not. Idempotent.",
    pathParams: { id: "GymID" },
    body: "GymSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole GymSpec, or its id differs from the path.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteGym",
    method: "delete",
    path: "/v1/gyms/{id}",
    summary: "Deletes a gym.",
    pathParams: { id: "GymID" },
    responses: {
      204: { description: "Deleted." },
      404: { description: "No such gym; the app counts it as deleted.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "listConnections",
    method: "get",
    path: "/v1/connections",
    summary: "The AIs the lifter has connected and not disconnected, oldest first.",
    responses: { 200: { description: "The connections.", body: "ConnectionList" }, ...lifterOnly },
  },
  {
    operationId: "putConnectionPreferences",
    method: "put",
    path: "/v1/connections/{id}/preferences",
    summary: "Sets auto-accept, saved check-ins and health sharing for one connection. Idempotent.",
    pathParams: { id: "ConnectionID" },
    body: "ConnectionPreferences",
    responses: {
      200: { description: "The connection as it is now.", body: "AiConnection" },
      400: { description: "Not a whole ConnectionPreferences.", body: "HttpError" },
      404: { description: "No such connection, or it was disconnected.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteConnection",
    method: "delete",
    path: "/v1/connections/{id}",
    summary: "Disconnects an AI: its tokens stop working at once, and its history stays attributed.",
    pathParams: { id: "ConnectionID" },
    responses: {
      204: { description: "Disconnected." },
      404: { description: "No such connection; the app counts it as disconnected.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putFeedback",
    method: "put",
    path: "/v1/feedback/{id}",
    summary: "Stores one message from Settings › Send feedback. Idempotent, so the outbox can resend.",
    pathParams: { id: "FeedbackID" },
    body: "FeedbackSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole FeedbackSpec, or its id differs from the path.", body: "HttpError" },
      429: { description: "Too many messages today; try again tomorrow.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
