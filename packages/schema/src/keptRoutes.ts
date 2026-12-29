// The routes behind "sign back in and find it all": what the app keeps for the
// lifter, their profile photo and run routes, and the body metrics a new phone reads
// back. Part of the ROUTES table in routes.ts; the shapes are in kept.ts.
import { KeptFileQuery, KeptQuery } from "./kept.ts";
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const KEPT_ROUTES: readonly Route[] = [
  {
    operationId: "getKept",
    method: "get",
    path: "/v1/kept",
    summary: "What the app keeps for the lifter, changed since a time or all of it.",
    query: KeptQuery,
    responses: {
      200: { description: "The values, and each file's version.", body: "Kept" },
      400: { description: "since is not an instant.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putKept",
    method: "put",
    path: "/v1/kept",
    summary: "Stores the values that changed on the phone. Idempotent; the last one sent wins.",
    body: "KeptItemsSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole KeptItemsSpec.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "getKeptFile",
    method: "get",
    path: "/v1/kept/file",
    summary: "The profile photo, or one route.",
    query: KeptFileQuery,
    responses: {
      200: { description: "The file.", body: "KeptFile" },
      400: { description: "key is not a kept key.", body: "HttpError" },
      404: { description: "No such file, or the lifter deleted it.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "putKeptFile",
    method: "put",
    path: "/v1/kept/file",
    summary: "Stores the profile photo or a route, or deletes it. Idempotent.",
    body: "KeptFileSpec",
    responses: {
      204: { description: "Stored, or deleted." },
      400: {
        description: "Not a whole KeptFileSpec, a progress photo, or the lifter's space is full.",
        body: "HttpError",
      },
      ...lifterOnly,
    },
  },
  {
    operationId: "listMetrics",
    method: "get",
    path: "/v1/metrics",
    summary: "Every body metric the lifter has, for a phone they just signed in on.",
    responses: { 200: { description: "The metrics.", body: "MetricList" }, ...lifterOnly },
  },
];
