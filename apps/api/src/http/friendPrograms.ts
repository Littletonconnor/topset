// The routes behind "Train with a friend", under /v1/programs: a program's
// link, what it opens, starting from it and stopping. Thin: parse, call a
// service. An AI's token is refused on every one, and MCP never reads friends.
import { Hono } from "hono";
import type { Context } from "hono";
import { ProgramJoin } from "@topset/schema/friendProgram.ts";
import { FriendCode } from "@topset/schema/friends.ts";
import { ProgramID } from "@topset/schema/ids.ts";
import { isFailure } from "../services/failures.ts";
import type { Failure } from "../services/failures.ts";
import {
  getSharedProgram,
  joinSharedProgram,
  leaveProgramFriends,
  putProgramLink,
} from "../services/friendPrograms.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { readBody } from "./readBody.ts";

const refuse = (c: Context<HttpEnv>, refused: Failure) =>
  c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));

const notFound = (c: Context<HttpEnv>) =>
  c.json({ error: "not_found", message: "Topset has nothing at this path." }, 404);

export function friendProgramRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .put("/:id/links/:code", async (c) => {
      const id = ProgramID.safeParse(c.req.param("id"));
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!id.success || !code.success) {
        return notFound(c);
      }
      const refused = await putProgramLink(deps, c.get("caller"), { programId: id.data, code: code.data });
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    })
    .delete("/:id/friends", async (c) => {
      const id = ProgramID.safeParse(c.req.param("id"));
      if (id.success) {
        await leaveProgramFriends(deps, c.get("caller"), id.data);
      }
      return c.body(null, 204);
    })
    .get("/links/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      if (!code.success) {
        return notFound(c);
      }
      const program = await getSharedProgram(deps, c.get("caller"), code.data);
      return isFailure(program) ? refuse(c, program) : c.json(program);
    })
    .post("/links/:code", async (c) => {
      const code = FriendCode.safeParse(c.req.param("code"));
      const join = await readBody(c, ProgramJoin);
      if (!code.success) {
        return notFound(c);
      }
      if (!join.success) {
        return c.json({ error: "invalid_input", message: "Send a ProgramJoin with your own program's id." }, 400);
      }
      const refused = await joinSharedProgram(deps, c.get("caller"), {
        code: code.data,
        programId: join.data.program_id,
      });
      return refused === null ? c.body(null, 204) : refuse(c, refused);
    });
}
