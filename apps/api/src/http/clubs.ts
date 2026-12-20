// /v1/friends/clubs (RFC 0030, part 10): the lifter's running clubs, and
// making, renaming, deleting, inviting to, joining, declining, leaving one and
// setting its goal.
// Thin: parse, call a service. Mounted under /v1/friends, whose middleware
// refuses an AI's token.
import { Hono } from "hono";
import type { Context } from "hono";
import { ClubGoal, ClubInvite, ClubRename, ClubSpec } from "@topset/schema/clubs.ts";
import { ClubID } from "@topset/schema/ids.ts";
import type { Caller, Deps } from "../services/caller.ts";
import { declineClub, inviteToClub, joinClub, makeClub } from "../services/clubActions.ts";
import { deleteClub, leaveClub } from "../services/clubEnd.ts";
import { renameClub, setClubGoal } from "../services/clubGoal.ts";
import { getClub, getClubs } from "../services/clubReads.ts";
import type { Failure } from "../services/failures.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";

type Act = (deps: Deps, caller: Caller, id: ClubID) => Promise<Failure | null>;

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

const invalid = (c: Context<HttpEnv>, message: string) => c.json({ error: "invalid_input", message }, 400);

export function clubRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  /** Runs `act`, then answers with the club as it now reads, or 204 when `empty`. */
  const respond = async (c: Context<HttpEnv>, act: Act, empty = false) => {
    const id = ClubID.safeParse(c.req.param("clubId"));
    if (!id.success) {
      return notFound(c);
    }
    const refused = await act(deps, c.get("caller"), id.data);
    if (refused !== null) {
      return refuse(c, refused);
    }
    if (empty) {
      return c.body(null, 204);
    }
    const club = await getClub(deps, c.get("caller"), id.data);
    return club === null ? notFound(c) : c.json(club);
  };
  return new Hono<HttpEnv>()
    .get("/clubs", async (c) => c.json(await getClubs(deps, c.get("caller"))))
    .put("/clubs/:clubId", async (c) => {
      const spec = ClubSpec.safeParse(await c.req.json().catch(() => null));
      if (!spec.success || spec.data.id !== c.req.param("clubId")) {
        return invalid(c, "Send a ClubSpec whose id matches the path.");
      }
      return respond(c, (d, caller) => makeClub(d, caller, spec.data));
    })
    .put("/clubs/:clubId/name", async (c) => {
      const rename = ClubRename.safeParse(await c.req.json().catch(() => null));
      if (!rename.success) {
        return invalid(c, "Send a ClubRename: a name of 1 to 40 characters.");
      }
      return respond(c, (d, caller, id) => renameClub(d, caller, { id, rename: rename.data }));
    })
    .delete("/clubs/:clubId", async (c) => respond(c, deleteClub, true))
    .post("/clubs/:clubId/invite", async (c) => {
      const invite = ClubInvite.safeParse(await c.req.json().catch(() => null));
      if (!invite.success) {
        return invalid(c, "Send a ClubInvite with 1 to 29 friend ids.");
      }
      return respond(c, (d, caller, id) => inviteToClub(d, caller, { id, friendIds: invite.data.friend_ids }));
    })
    .post("/clubs/:clubId/join", async (c) => respond(c, joinClub))
    .post("/clubs/:clubId/decline", async (c) => respond(c, declineClub, true))
    .post("/clubs/:clubId/leave", async (c) => respond(c, leaveClub, true))
    .put("/clubs/:clubId/goal", async (c) => {
      const goal = ClubGoal.safeParse(await c.req.json().catch(() => null));
      if (!goal.success) {
        return invalid(c, "Send a ClubGoal: goal_m in metres.");
      }
      return respond(c, (d, caller, id) => setClubGoal(d, caller, { id, goal: goal.data }));
    });
}
