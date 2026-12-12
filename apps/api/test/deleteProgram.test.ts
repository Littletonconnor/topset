// DELETE /v1/programs/:id: the lifter deletes a program on the phone.
import { ProposalID } from "@topset/schema/ids.ts";
import { ProposeSessionAdjustmentInput } from "@topset/schema/mcp/writeProgram.ts";
import type { ProgramUpload } from "@topset/schema/programSync.ts";
import { ProgramList } from "@topset/schema/syncRoutes.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { proposals } from "../src/db/proposals.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { isFailure } from "../src/services/failures.ts";
import { getActiveProgram, getProgram } from "../src/services/programs.ts";
import { proposeSessionAdjustment } from "../src/services/proposeAdjustment.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { newProgramUpload, seededDays } from "./programUploads.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
/** The seeded program's days, read before either test can delete it: tests run in any order. */
let days: Awaited<ReturnType<typeof seededDays>>;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
const auth = { authorization: `Bearer ${devToken(athleteId)}` };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  served = await serveApp(database.deps);
  days = await seededDays(database.deps, lifter);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const put = async (upload: ProgramUpload) =>
  fetch(`${served.url}/v1/programs/${upload.id}`, {
    method: "PUT",
    headers: { ...auth, "content-type": "application/json" },
    body: JSON.stringify(upload),
  });
const remove = async (id: string) => fetch(`${served.url}/v1/programs/${id}`, { method: "DELETE", headers: auth });

describe("DELETE /v1/programs/:id", () => {
  it("takes the program out of the list and every read; a second delete answers 404", async () => {
    const upload = newProgramUpload(days);
    expect((await put(upload)).status).toBe(204);

    expect((await remove(upload.id)).status).toBe(204);

    const listed = ProgramList.parse(await (await fetch(`${served.url}/v1/programs`, { headers: auth })).json());
    expect(listed.programs.some((row) => row.program.id === upload.id)).toBe(false);
    expect(await getProgram(database.deps, lifter, upload.id)).toBeNull();
    expect((await remove(upload.id)).status).toBe(404);
  });

  it("stays deleted when an upload of it arrives late", async () => {
    const upload = newProgramUpload(days);
    await put(upload);
    await remove(upload.id);

    expect((await put(upload)).status).toBe(204);

    expect(await getProgram(database.deps, lifter, upload.id)).toBeNull();
  });

  it("makes a change an AI drafted against the deleted program stale", async () => {
    const active = await getActiveProgram(database.deps, lifter);
    if (active === null) {
      throw new Error("week3 seeds an active program");
    }
    const ai = await connectAi(database.deps, athleteId);
    const input = ProposeSessionAdjustmentInput.parse({
      date: "2026-12-15",
      changes: [{ op: "scale_load", pct: -10 }],
      reason: "Slept four hours; lighter today.",
      idempotency_key: "delete-program-stale",
    });
    const drafted = await proposeSessionAdjustment(database.deps, ai, input);
    if (isFailure(drafted)) {
      throw new Error(drafted.error.message);
    }

    expect((await remove(active.program.id)).status).toBe(204);

    const [row] = await database.deps.db
      .select({ status: proposals.status })
      .from(proposals)
      .where(and(eq(proposals.athleteId, athleteId), eq(proposals.id, ProposalID.parse(drafted.proposal.id))));
    expect(row?.status).toBe("stale");
    expect(await getActiveProgram(database.deps, lifter)).toBeNull();
  });
});
