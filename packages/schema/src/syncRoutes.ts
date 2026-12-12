// The routes that keep programs, custom exercises and the change log in step
// between the phone and the API. Part of the ROUTES table in routes.ts.
import { z } from "zod";
import { CustomExercise } from "./exercise.ts";
import { ChangeID } from "./ids.ts";
import { ProgramRecord } from "./programSync.ts";
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

export const ProgramList = z.object({ programs: z.array(ProgramRecord) });
export const CustomExerciseList = z.object({ exercises: z.array(CustomExercise) });

/** What an undo did: the new change-log entry and, for a program, the version it wrote. */
export const UndoResult = z.object({
  change_id: ChangeID,
  result: z.object({ version: z.number().int().min(1).nullable(), display: z.string() }),
  /** Pending drafts the undo made stale. */
  warnings: z.array(z.string()),
});

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const SYNC_ROUTES: readonly Route[] = [
  {
    operationId: "listPrograms",
    method: "get",
    path: "/v1/programs",
    summary: "Every program with its versions and overrides, drafts left out.",
    responses: { 200: { description: "The programs, oldest first.", body: "ProgramList" }, ...lifterOnly },
  },
  {
    operationId: "putProgram",
    method: "put",
    path: "/v1/programs/{id}",
    summary: "Creates or updates a program from the phone. Idempotent, so the outbox can resend.",
    pathParams: { id: "ProgramID" },
    body: "ProgramUpload",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a valid upload, or it names an exercise the lifter doesn't have.", body: "HttpError" },
      409: { description: "The server holds a different version under that number.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteProgram",
    method: "delete",
    path: "/v1/programs/{id}",
    summary:
      "Deletes a program: it leaves every list and read, versions and overrides with it. Workouts logged on it stay.",
    pathParams: { id: "ProgramID" },
    responses: {
      204: { description: "Deleted." },
      404: { description: "No such program; the app counts it as deleted.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "listExercises",
    method: "get",
    path: "/v1/exercises",
    summary: "The lifter's custom exercises. The catalog ships with the app.",
    responses: { 200: { description: "The exercises, oldest first.", body: "CustomExerciseList" }, ...lifterOnly },
  },
  {
    operationId: "putExercise",
    method: "put",
    path: "/v1/exercises/{id}",
    summary: "Creates or replaces a custom exercise. Idempotent.",
    pathParams: { id: "CustomExerciseID" },
    body: "CustomExerciseSpec",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole custom exercise, or its id differs from the path.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "deleteExercise",
    method: "delete",
    path: "/v1/exercises/{id}",
    summary:
      "Deletes a custom exercise: it leaves the list and can't be named in a new program. Sets logged with it keep its name.",
    pathParams: { id: "CustomExerciseID" },
    responses: {
      204: { description: "Deleted." },
      404: { description: "No such exercise; the app counts it as deleted.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "undoChange",
    method: "post",
    path: "/v1/changes/{id}/undo",
    summary: "Undoes a change from the change log, as a new change that points at it.",
    pathParams: { id: "ChangeID" },
    body: "UndoRequest",
    responses: {
      200: { description: "Undone.", body: "UndoResult" },
      404: { description: "No such change for this lifter.", body: "ToolError" },
      409: { description: "Already undone, or it can't be.", body: "ToolError" },
      ...lifterOnly,
    },
  },
];
