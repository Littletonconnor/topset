// The lifter's own exercises, known for the length of one request: a workout,
// program or Home card that names one reads its name and muscles like a
// catalog lift's. Only the routes that read exercises load them.
import type { Hono } from "hono";
import { withOwnExercises } from "../services/catalog.ts";
import { listCustomExercises } from "../services/customExercises.ts";
import type { HttpEnv, HttpOptions } from "./context.ts";

/** Every route group that looks an exercise up by id. */
const READS_EXERCISES = ["sessions", "reports", "proposals", "changes", "programs", "friends", "home", "insights"];

/** Registered after sign-in, which says whose exercises they are. */
export function knowOwnExercises(app: Hono<HttpEnv>, { deps }: Pick<HttpOptions, "deps">): void {
  for (const group of READS_EXERCISES) {
    app.use(`/v1/${group}/*`, async (c, next) => {
      const rows = await listCustomExercises(deps, c.get("caller"));
      await withOwnExercises(rows, next);
    });
  }
}
