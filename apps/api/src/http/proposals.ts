// /v1/proposals and /v1/changes: the lifter's side of AI drafts. The app lists
// drafts, accepts or rejects them, and undoes changes from the change log.
import { Hono } from "hono";
import { createMiddleware } from "hono/factory";
import { z } from "zod";
import { ProposalStatus } from "@topset/schema/audit.ts";
import { ChangeID, ProposalID } from "@topset/schema/ids.ts";
import { acceptProposal, rejectProposal } from "../services/decide-proposal.ts";
import { type Failure, isFailure } from "../services/failures.ts";
import { listProposals } from "../services/proposals.ts";
import { undoChange } from "../services/revert-change.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

const STATUS_OF: Record<Failure["error"]["code"], 400 | 403 | 404 | 409 | 429> = {
  invalid_input: 400,
  unknown_exercise: 400,
  unknown_lift: 400,
  lint_failed: 400,
  period_open: 409,
  not_found: 404,
  stale_base_version: 409,
  not_allowed: 409,
  not_owner: 403,
  scope_missing: 403,
  rate_limited: 429,
};

const Listing = z.object({ status: z.union([ProposalStatus, z.literal("all")]).default("pending") });
const Rejection = z.object({ note: z.string().min(1).max(280).nullable().default(null) });

const notFound = { error: "not_found" } as const;

/** Deciding and undoing belong to the lifter in the app; an AI connection uses its own tools. */
const lifterOnly = createMiddleware<HttpEnv>(async (c, next) => {
  if (c.get("caller").actor.kind === "ai")
    return c.json({ error: "forbidden", message: "Only the lifter can do this, in the app." }, 403);
  await next();
  return undefined;
});

export function proposalRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => {
      const query = Listing.safeParse(c.req.query());
      if (!query.success)
        return c.json({ error: "invalid_input", message: "status is a proposal status or all." }, 400);
      return c.json({ proposals: await listProposals(deps, c.get("caller"), query.data) });
    })
    .post("/:id/accept", async (c) => {
      const id = ProposalID.safeParse(c.req.param("id"));
      if (!id.success) return c.json(notFound, 404);
      const result = await acceptProposal(deps, c.get("caller"), id.data);
      return isFailure(result) ? c.json(result, STATUS_OF[result.error.code]) : c.json(result);
    })
    .post("/:id/reject", async (c) => {
      const id = ProposalID.safeParse(c.req.param("id"));
      const body = Rejection.safeParse(await c.req.json().catch(() => ({})));
      if (!id.success) return c.json(notFound, 404);
      if (!body.success) return c.json({ error: "invalid_input", message: "note is up to 280 characters." }, 400);
      const result = await rejectProposal(deps, c.get("caller"), { id: id.data, note: body.data.note });
      return isFailure(result) ? c.json(result, STATUS_OF[result.error.code]) : c.json(result);
    });
}

export function changeRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>().use(lifterOnly).post("/:id/undo", async (c) => {
    const id = ChangeID.safeParse(c.req.param("id"));
    if (!id.success) return c.json(notFound, 404);
    const result = await undoChange(deps, c.get("caller"), id.data);
    if (isFailure(result)) return c.json(result, STATUS_OF[result.error.code]);
    return c.json({ change_id: result.changeId, result: result.undone, warnings: result.staled });
  });
}
