// The routes that keep Home in step between the phone and the API: the
// lifter's layout and goals go up, the AI's insights come down, and what the
// lifter does to an insight goes up as an event. Part of the ROUTES table in
// routes.ts.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const HOME_ROUTES: readonly Route[] = [
  {
    operationId: "getHomeLayout",
    method: "get",
    path: "/v1/home/layout",
    summary: "The lifter's Home layout and AI cadences.",
    responses: {
      200: { description: "The layout.", body: "HomeLayout" },
      404: { description: "The phone hasn't sent a layout yet.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putHomeLayout",
    method: "put",
    path: "/v1/home/layout",
    summary: "Replaces the lifter's Home layout. Idempotent, so the outbox can resend.",
    body: "HomeLayoutSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole HomeLayoutSpec.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "listGoals",
    method: "get",
    path: "/v1/goals",
    summary: "The lifter's goals, active and reached.",
    responses: { 200: { description: "The goals.", body: "LifterGoalList" }, ...lifterOnly },
  },
  {
    operationId: "putGoal",
    method: "put",
    path: "/v1/goals/{id}",
    summary: "Creates or replaces one goal. Idempotent.",
    pathParams: { id: "LifterGoalID" },
    body: "LifterGoalSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole LifterGoalSpec, or its id differs from the path.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "listInsights",
    method: "get",
    path: "/v1/insights",
    summary: "Active and pinned insights from every AI, and the lifter's suppressions, for Home and Settings.",
    responses: { 200: { description: "The insights.", body: "InsightList" }, ...lifterOnly },
  },
  {
    operationId: "postInsightEvent",
    method: "post",
    path: "/v1/insights/{id}/events",
    summary:
      "Records what the lifter did to an insight: seen, pinned, dismissed, show less, answered. Dismissals become suppressions. Idempotent by event id.",
    pathParams: { id: "InsightID" },
    body: "InsightEventSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole InsightEventSpec.", body: "HttpError" },
      404: { description: "No such insight for this lifter.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteSuppression",
    method: "delete",
    path: "/v1/suppressions/{id}",
    summary: "Lifts a dismissal early, from Settings › Home › Your AI. Idempotent.",
    pathParams: { id: "SuppressionID" },
    responses: { 204: { description: "Lifted, or already gone." }, ...lifterOnly },
  },
];
