// The routes behind "Train with a friend": the link to one of the lifter's
// programs, what opening it shows, and starting from it. The friends on the
// running program come with the Friends tab. MCP never reads these.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

export const FRIEND_PROGRAM_ROUTES: readonly Route[] = [
  {
    operationId: "putProgramLink",
    method: "put",
    path: "/v1/programs/{id}/links/{code}",
    summary: "Makes a link to the program, under a code the phone chose. Idempotent.",
    pathParams: { id: "ProgramID", code: "FriendCode" },
    responses: {
      204: { description: "The link works." },
      404: { description: "The lifter's profile isn't on the server yet.", body: "HttpError" },
      409: { description: "Another program has this code.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "leaveProgramFriends",
    method: "delete",
    path: "/v1/programs/{id}/friends",
    summary: "Stops running the program with friends and ends its links. The program stays. Idempotent.",
    pathParams: { id: "ProgramID" },
    responses: { 204: { description: "Stopped." }, ...lifterOnly },
  },
  {
    operationId: "getSharedProgram",
    method: "get",
    path: "/v1/programs/links/{code}",
    summary: "The program behind a friend's link, with no weights or notes in it.",
    pathParams: { code: "FriendCode" },
    responses: {
      200: { description: "The program.", body: "SharedProgram" },
      404: { description: "No such link, or its sender stopped it.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "joinSharedProgram",
    method: "post",
    path: "/v1/programs/links/{code}",
    summary: "Runs the reader's own copy together with the sender, and makes them friends. Idempotent.",
    pathParams: { code: "FriendCode" },
    body: "ProgramJoin",
    responses: {
      204: { description: "Together." },
      400: { description: "Not a ProgramJoin.", body: "HttpError" },
      404: { description: "No such link, or the lifter's profile isn't on the server yet.", body: "HttpError" },
      409: { description: "Your own link, four people already run it, or a friend limit reached.", body: "HttpError" },
      ...lifterOnly,
    },
  },
];
