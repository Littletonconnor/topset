// The route sweep's cases for /v1/programs and /v1/exercises, kept apart so sweepRoutes.ts stays short.
import { CustomExerciseList, ProgramList } from "@topset/schema/syncRoutes.ts";
import { userCaller } from "../src/services/caller.ts";
import { customExercise, newProgramUpload, seededDays } from "./programUploads.ts";
import type { SweepContext } from "./sweepCases.ts";
import type { RouteCase } from "./sweepRoutes.ts";

const json = (ctx: SweepContext) => ({ ...ctx.headers, "content-type": "application/json" });

export const PROGRAM_ROUTE_CASES: Readonly<Record<string, RouteCase>> = {
  "GET /v1/programs": {
    budget: "mcp_read",
    status: 200,
    output: ProgramList.extend({ programs: ProgramList.shape.programs.min(1) }),
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/programs`, { headers: ctx.headers }),
  },
  "PUT /v1/programs/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const upload = newProgramUpload(await seededDays(ctx.deps, userCaller(ctx.athleteId)));
      const body = JSON.stringify(upload);
      return new Request(`${ctx.url}/v1/programs/${upload.id}`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "DELETE /v1/programs/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const upload = newProgramUpload(await seededDays(ctx.deps, userCaller(ctx.athleteId)));
      const stored = await fetch(`${ctx.url}/v1/programs/${upload.id}`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify(upload),
      });
      if (stored.status !== 204) {
        throw new Error(`Storing a program for the sweep answered ${stored.status}.`);
      }
      return new Request(`${ctx.url}/v1/programs/${upload.id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
  "GET /v1/exercises": {
    budget: "mcp_read",
    status: 200,
    output: CustomExerciseList,
    signedIn: true,
    make: (ctx) => new Request(`${ctx.url}/v1/exercises`, { headers: ctx.headers }),
  },
  "PUT /v1/exercises/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: (ctx) => {
      const exercise = customExercise();
      const body = JSON.stringify(exercise);
      return new Request(`${ctx.url}/v1/exercises/${exercise.id}`, { method: "PUT", headers: json(ctx), body });
    },
  },
  "DELETE /v1/exercises/:id": {
    budget: "sync_push",
    status: 204,
    signedIn: true,
    make: async (ctx) => {
      const exercise = customExercise();
      const stored = await fetch(`${ctx.url}/v1/exercises/${exercise.id}`, {
        method: "PUT",
        headers: json(ctx),
        body: JSON.stringify(exercise),
      });
      if (stored.status !== 204) {
        throw new Error(`Storing an exercise for the sweep answered ${stored.status}.`);
      }
      return new Request(`${ctx.url}/v1/exercises/${exercise.id}`, { method: "DELETE", headers: ctx.headers });
    },
  },
};
