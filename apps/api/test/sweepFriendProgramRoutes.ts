// The route sweep's cases for a program sent to a friend: the sweep's friend
// sends theirs, and the sweep's lifter opens it and starts from it.
import { SharedProgram } from "@topset/schema/friendProgram.ts";
import { ProgramID } from "@topset/schema/ids.ts";
import { userCaller } from "../src/services/caller.ts";
import { putProgramLink } from "../src/services/friendPrograms.ts";
import { putLinkPicture } from "../src/services/linkPictures.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { jpegOf } from "./sharedLinkSpecs.ts";
import type { SweepContext } from "./sweepCases.ts";
import { friendOf } from "./sweepFriendRoutes.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

/** The friend's running program, sent as a link. */
async function sentProgram(ctx: SweepContext): Promise<{ code: string }> {
  const { id } = await friendOf(ctx);
  const code = "SWEEP00002";
  const running = await getActiveProgram(ctx.deps, userCaller(id));
  if (running === null) {
    throw new Error("week3 seeds an active program");
  }
  await putProgramLink(ctx.deps, userCaller(id), { programId: running.program.id, code });
  // The phone sends the picture right after; without one, the page of a new link waits for it.
  await putLinkPicture(ctx.deps, userCaller(id), { code, spec: { jpeg_base64: jpegOf(7) } });
  return { code };
}

export const FRIEND_PROGRAM_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /p/:code": {
    budget: "mcp_read",
    status: 200,
    signedIn: false,
    make: async (ctx) => new Request(`${ctx.url}/p/${(await sentProgram(ctx)).code}`),
  },
  "PUT /v1/programs/:id/links/:code": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const { program } = (await getActiveProgram(ctx.deps, userCaller(ctx.athleteId))) ?? {};
      return new Request(`${ctx.url}/v1/programs/${program?.id ?? ""}/links/SWEEP00001`, {
        method: "PUT",
        headers: ctx.headers,
      });
    },
  },
  "DELETE /v1/programs/:id/friends": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) =>
      new Request(`${ctx.url}/v1/programs/${newId("prg", ProgramID)}/friends`, {
        method: "DELETE",
        headers: ctx.headers,
      }),
  },
  "GET /v1/programs/links/:code": {
    budget: "mcp_read",
    status: 200,
    output: SharedProgram,
    signedIn: true,
    make: async (ctx) =>
      new Request(`${ctx.url}/v1/programs/links/${(await sentProgram(ctx)).code}`, { headers: ctx.headers }),
  },
  "POST /v1/programs/links/:code": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) =>
      new Request(`${ctx.url}/v1/programs/links/${(await sentProgram(ctx)).code}`, {
        method: "POST",
        headers: json(ctx),
        body: JSON.stringify({ program_id: newId("prg", ProgramID) }),
      }),
  },
};
