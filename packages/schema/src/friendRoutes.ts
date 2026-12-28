// The Friends routes: the lifter's friend link, adding through
// someone else's, the Friends tab and a friend's page, the sharing
// switches, and remove, block and report. Part of the ROUTES table in
// routes.ts. The app reads them with the lifter's session; MCP never does.
import { signedOut } from "./route.ts";
import type { Route, RouteResponse } from "./route.ts";

const lifterOnly: Record<number, RouteResponse> = {
  403: { description: "Only the lifter can do this, in the app.", body: "HttpError" },
  ...signedOut,
};

const notFriends: Record<number, RouteResponse> = {
  404: { description: "Not friends, or no such workout.", body: "HttpError" },
  ...lifterOnly,
};

export const FRIEND_ROUTES: readonly Route[] = [
  {
    operationId: "getFriendLink",
    method: "get",
    path: "/v1/friends/link",
    summary: "The lifter's friend link, made on first ask.",
    responses: {
      200: { description: "The link.", body: "FriendLink" },
      404: { description: "The lifter's profile isn't on the server yet.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "replaceFriendLink",
    method: "post",
    path: "/v1/friends/link",
    summary: "A new friend link; the old one stops working.",
    responses: {
      200: { description: "The new link.", body: "FriendLink" },
      404: { description: "The lifter's profile isn't on the server yet.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "getFriendInvite",
    method: "get",
    path: "/v1/friends/invites/{code}",
    summary: "Who a friend link belongs to, for “Add Sam as a friend?”.",
    pathParams: { code: "FriendCode" },
    responses: {
      200: { description: "The link's owner.", body: "FriendInvite" },
      404: { description: "No such link, or it was replaced.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "acceptFriendInvite",
    method: "post",
    path: "/v1/friends/invites/{code}",
    summary: "Adds the link's owner as a friend, both ways. Idempotent.",
    pathParams: { code: "FriendCode" },
    responses: {
      200: { description: "The new friend.", body: "Friend" },
      404: {
        description: "No such link, it was replaced, or the lifter's profile isn't on the server yet.",
        body: "HttpError",
      },
      409: { description: "Your own link, a block between you, or a friend limit reached.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "getFriends",
    method: "get",
    path: "/v1/friends",
    summary: "The Friends tab: this week, latest workouts and strength boards.",
    responses: { 200: { description: "The tab.", body: "FriendsTab" }, ...lifterOnly },
  },
  {
    operationId: "getFriendsMonth",
    method: "get",
    path: "/v1/friends/month",
    summary: "Friends in last calendar month: days, strength gained, new bests and three awards.",
    responses: { 200: { description: "The month.", body: "FriendsMonth" }, ...lifterOnly },
  },
  {
    operationId: "getFriendLeaderboard",
    method: "get",
    path: "/v1/friends/leaderboard",
    summary: "The lifter and their friends: challenges won, records, weeks finished and new bests.",
    responses: { 200: { description: "The leaderboard.", body: "FriendLeaderboard" }, ...lifterOnly },
  },
  {
    operationId: "getAutomaticChallenges",
    method: "get",
    path: "/v1/friends/automatic",
    summary: "The challenges that start themselves every week or month: which are on, and where everyone stands.",
    responses: { 200: { description: "All five.", body: "AutomaticChallenges" }, ...lifterOnly },
  },
  {
    operationId: "putAutomaticChallenge",
    method: "put",
    path: "/v1/friends/automatic/{kind}",
    summary: "Turns a challenge that starts itself on or off. Idempotent.",
    pathParams: { kind: "AutomaticKind" },
    body: "AutomaticSwitch",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not an AutomaticSwitch.", body: "HttpError" },
      404: { description: "No such challenge.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "getFriendSharing",
    method: "get",
    path: "/v1/friends/sharing",
    summary: "What friends see of the lifter.",
    responses: { 200: { description: "The switches.", body: "FriendSharing" }, ...lifterOnly },
  },
  {
    operationId: "putFriendSharing",
    method: "put",
    path: "/v1/friends/sharing",
    summary: "Sets what friends see of the lifter, for every friend at once.",
    body: "FriendSharing",
    responses: {
      204: { description: "Stored." },
      400: { description: "Not a whole FriendSharing.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "getFriendLifts",
    method: "get",
    path: "/v1/friends/lifts/{exerciseId}",
    summary: "Each friend's last 6 months on one lift. Weights only from friends who share them.",
    pathParams: { exerciseId: "CatalogExerciseID" },
    responses: { 200: { description: "Friends who train it, or an empty list.", body: "FriendLifts" }, ...lifterOnly },
  },
  {
    operationId: "getFriend",
    method: "get",
    path: "/v1/friends/{id}",
    summary: "A friend's page.",
    pathParams: { id: "AthleteID" },
    responses: { 200: { description: "The page.", body: "FriendPage" }, ...notFriends },
  },
  {
    operationId: "removeFriend",
    method: "delete",
    path: "/v1/friends/{id}",
    summary: "Ends a friendship, both ways. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: { 204: { description: "Removed." }, ...lifterOnly },
  },
  {
    operationId: "blockFriend",
    method: "post",
    path: "/v1/friends/{id}/block",
    summary: "Removes the friend and stops them adding the lifter again. Never announced. Idempotent.",
    pathParams: { id: "AthleteID" },
    responses: { 204: { description: "Blocked." }, ...lifterOnly },
  },
  {
    operationId: "reportFriend",
    method: "put",
    path: "/v1/friends/{id}/report",
    summary: "Reports a friend to Topset's developer, and blocks them. Idempotent by report id.",
    pathParams: { id: "AthleteID" },
    body: "FriendReportSpec",
    responses: {
      204: { description: "Reported and blocked." },
      400: { description: "Not a FriendReportSpec.", body: "HttpError" },
      ...lifterOnly,
    },
  },
  {
    operationId: "cheerWorkout",
    method: "put",
    path: "/v1/friends/{id}/workouts/{sessionId}/cheer",
    summary: "Retired: cheers are gone. Answers as done for older apps and changes nothing.",
    pathParams: { id: "AthleteID", sessionId: "SessionID" },
    responses: { 204: { description: "Nothing changed." }, ...lifterOnly },
  },
  {
    operationId: "uncheerWorkout",
    method: "delete",
    path: "/v1/friends/{id}/workouts/{sessionId}/cheer",
    summary: "Retired: cheers are gone. Answers as done for older apps and changes nothing.",
    pathParams: { id: "AthleteID", sessionId: "SessionID" },
    responses: { 204: { description: "Nothing changed." }, ...lifterOnly },
  },
  {
    operationId: "getClubs",
    method: "get",
    path: "/v1/friends/clubs",
    summary: "Retired: running clubs are gone. Answers an empty list, which older apps still read.",
    responses: { 200: { description: "No clubs.", body: "RetiredClubs" }, ...lifterOnly },
  },
];
