// /v1/programs and /v1/exercises: what the phone builds offline, sent up
// whole, and read back when a phone restores. Thin: parse, call a service.
import { Hono } from "hono";
import { CustomExerciseSpec } from "@topset/schema/exercise.ts";
import { CustomExerciseID, ProgramID } from "@topset/schema/ids.ts";
import { ProgramUpload } from "@topset/schema/programSync.ts";
import { deleteProgram } from "../services/deleteProgram.ts";
import { deleteCustomExercise, listCustomExercises, saveCustomExercise } from "../services/customExercises.ts";
import { listPrograms } from "../services/programList.ts";
import { saveProgram } from "../services/programUpload.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";
import { failureStatus } from "./failureStatus.ts";
import { friendProgramRoutes } from "./friendPrograms.ts";
import { lifterOnly } from "./lifterOnly.ts";
import { readBody } from "./readBody.ts";

export function programRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .route("/", friendProgramRoutes(options))
    .get("/", async (c) => c.json({ programs: await listPrograms(deps, c.get("caller")) }))
    .put("/:id", async (c) => {
      const upload = await readBody(c, ProgramUpload);
      if (!upload.success || upload.data.id !== c.req.param("id")) {
        return c.json(
          { error: "invalid_input", message: "Send a whole ProgramUpload whose id matches the path." },
          400,
        );
      }
      const refused = await saveProgram(deps, c.get("caller"), upload.data);
      if (refused !== null) {
        return c.json({ error: refused.error.code, message: refused.error.message }, failureStatus(refused));
      }
      return c.body(null, 204);
    })
    .delete("/:id", async (c) => {
      const id = ProgramID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteProgram(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}

export function exerciseRoutes(options: Pick<HttpOptions, "deps">) {
  const { deps } = options;
  return new Hono<HttpEnv>()
    .use(lifterOnly)
    .get("/", async (c) => c.json({ exercises: await listCustomExercises(deps, c.get("caller")) }))
    .put("/:id", async (c) => {
      const spec = await readBody(c, CustomExerciseSpec);
      if (!spec.success || spec.data.id !== c.req.param("id")) {
        return c.json(
          { error: "invalid_input", message: "Send a whole custom exercise whose id matches the path." },
          400,
        );
      }
      await saveCustomExercise(deps, c.get("caller"), spec.data);
      return c.body(null, 204);
    })
    .delete("/:id", async (c) => {
      const id = CustomExerciseID.safeParse(c.req.param("id"));
      const deleted = id.success && (await deleteCustomExercise(deps, c.get("caller"), id.data));
      return deleted ? c.body(null, 204) : c.json({ error: "not_found" }, 404);
    });
}
