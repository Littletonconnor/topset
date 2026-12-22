// /v1/proposals and /v1/changes: the lifter's side of AI drafts. The app lists
// drafts, accepts or rejects them, and undoes changes from the change log.
import { Hono } from "hono";
import { ProposalAcceptance, ProposalListQuery, ProposalRejection, UndoRequest } from "@topset/schema/audit.ts";
import { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import { acceptProposal, rejectProposal } from "../services/decideProposal.ts";
import { isFailure } from "../services/failures.ts";
import { listProposals } from "../services/proposalList.ts";
import { undoChange } from "../services/revertChange.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { lifterOnly } from "./lifterOnly.ts";

const notFound = { error: "not_found" } as const;

export function proposalRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => {
      const query = ProposalListQuery.safeParse(c.req.query());
      if (!query.success) {
        return c.json({ error: "invalid_input", message: "status is a proposal status or all." }, 400);
      }
      return c.json({ proposals: await listProposals(deps, c.get("caller"), query.data) });
    })
    .post("/:id/accept", async (c) => {
      const id = ProposalID.safeParse(c.req.param("id"));
      const body = ProposalAcceptance.safeParse(await c.req.json().catch(() => ({})));
      if (!id.success) {
        return c.json(notFound, 404);
      }
      if (!body.success) {
        return c.json({ error: "invalid_input", message: "change_id, version_id and override_id are typed ids." }, 400);
      }
      const result = await acceptProposal(deps, c.get("caller"), { id: id.data, ids: body.data });
      return isFailure(result) ? c.json(result, failureStatus(result)) : c.json(result);
    })
    .post("/:id/reject", async (c) => {
      const id = ProposalID.safeParse(c.req.param("id"));
      const body = ProposalRejection.safeParse(await c.req.json().catch(() => ({})));
      if (!id.success) {
        return c.json(notFound, 404);
      }
      if (!body.success) {
        return c.json({ error: "invalid_input", message: "note is up to 280 characters." }, 400);
      }
      const { note, change_id: changeId } = body.data;
      const result = await rejectProposal(deps, c.get("caller"), { id: id.data, note, changeId });
      return isFailure(result) ? c.json(result, failureStatus(result)) : c.json(result);
    });
}

export function changeRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().use(lifterOnly).post("/:id/undo", async (c) => {
    const id = ChangeID.safeParse(c.req.param("id"));
    const body = UndoRequest.safeParse(await c.req.json().catch(() => ({})));
    if (!id.success) {
      return c.json(notFound, 404);
    }
    if (!body.success) {
      return c.json({ error: "invalid_input", message: "change_id is a ChangeID." }, 400);
    }
    const result = await undoChange(deps, c.get("caller"), { id: id.data, undoId: body.data.change_id });
    if (isFailure(result)) {
      return c.json(result, failureStatus(result));
    }
    return c.json({ change_id: result.changeId, result: result.undone, warnings: result.staled });
  });
}
