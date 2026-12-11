// Deciding and undoing AI drafts under ids the phone already gave them, so the
// phone's change log and the server's name the same change.
import { ChangeID, SessionOverrideID, VersionID } from "@topset/schema/ids.ts";
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { Proposal } from "@topset/schema/audit.ts";
import type { ProgramUpload } from "@topset/schema/programSync.ts";
import { ProgramList, UndoResult } from "@topset/schema/syncRoutes.ts";
import { and, eq } from "drizzle-orm";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { changeEvents } from "../src/db/changes.ts";
import { devToken } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { newProgramUpload, seededDays } from "./programUploads.ts";
import { PROGRAM_SPEC } from "./programSpec.ts";
import { serveApp } from "./serve.ts";
import type { Served } from "./serve.ts";

let database: TestDatabase;
let served: Served;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);
const auth = { authorization: `Bearer ${devToken(athleteId)}` };
const jsonAuth = { ...auth, "content-type": "application/json" };

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
  served = await serveApp(database.deps);
});

afterAll(async () => {
  await served.close();
  await database.drop();
});

const put = async (path: string, body: unknown) =>
  fetch(`${served.url}${path}`, { method: "PUT", headers: jsonAuth, body: JSON.stringify(body) });
const post = async (path: string, body: unknown = {}) =>
  fetch(`${served.url}${path}`, { method: "POST", headers: jsonAuth, body: JSON.stringify(body) });
const putProgram = async (upload: ProgramUpload) => put(`/v1/programs/${upload.id}`, upload);

async function listed() {
  const response = await fetch(`${served.url}/v1/programs`, { headers: auth });
  return ProgramList.parse(await response.json()).programs;
}

async function change(id: string) {
  const [row] = await database.deps.db
    .select()
    .from(changeEvents)
    .where(and(eq(changeEvents.athleteId, athleteId), eq(changeEvents.id, ChangeID.parse(id))));
  return row;
}

async function active() {
  const found = await getActiveProgram(database.deps, lifter);
  if (found === null) {
    throw new Error("an active program");
  }
  return found;
}

/** A fresh active program from the phone, started this block, so tests in any order draft against it. */
async function freshActive() {
  await putProgram(newProgramUpload(await seededDays(database.deps, lifter), "active"));
  return active();
}

describe("deciding drafts under the phone's ids", () => {
  it("accepts a change as the version the phone already named, and a resent accept answers the same", async () => {
    const found = await freshActive();
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const out = okOf(
      await mcp.call("propose_program_change", {
        program_id: found.program.id,
        base_version: found.version.number,
        title: "Fewer sets on day one",
        changes: [
          { op: "update_prescription", slot_key: found.version.days[0]?.prescriptions[0]?.slot_key, set: { sets: 2 } },
        ],
        ...write(),
      }),
      program.ProposeProgramChangeOutput,
    );
    const ids = { change_id: newId("chg", ChangeID), version_id: newId("ver", VersionID) };
    const first = await post(`/v1/proposals/${out.proposal.id}/accept`, ids);
    expect(Proposal.parse(await first.json()).result_version_id).toBe(ids.version_id);
    const again = await post(`/v1/proposals/${out.proposal.id}/accept`, ids);
    expect(again.status).toBe(200);
    expect((await active()).version.id).toBe(ids.version_id);
    expect((await change(ids.change_id))?.action).toBe("proposal.decided");
  });

  it("starts an accepted new program under the phone's version id", async () => {
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const out = okOf(
      await mcp.call("propose_program", { program: PROGRAM_SPEC, ...write() }),
      program.ProposeProgramOutput,
    );
    const ids = { change_id: newId("chg", ChangeID), version_id: newId("ver", VersionID) };
    const accepted = Proposal.parse(await (await post(`/v1/proposals/${out.proposal.id}/accept`, ids)).json());
    const now = await active();
    expect([now.program.id, now.version.id]).toEqual([accepted.program_id, ids.version_id]);
  });
});

describe("deciding session adjustments under the phone's ids", () => {
  it("turns an accepted session adjustment into that week's override, and undo deletes it", async () => {
    const found = await freshActive();
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const day = found.version.days.find((candidate) => candidate.weekday !== null) ?? found.version.days[0];
    const out = okOf(
      await mcp.call("propose_session_adjustment", {
        date: "2026-12-16",
        day_key: day?.day_key,
        changes: [{ op: "change_sets", delta: -1 }],
        ...write(),
      }),
      program.ProposeSessionAdjustmentOutput,
    );
    const ids = { change_id: newId("chg", ChangeID), override_id: newId("ovr", SessionOverrideID) };
    expect((await post(`/v1/proposals/${out.proposal.id}/accept`, ids)).status).toBe(200);
    const overrides = () => listed().then((rows) => rows.find((row) => row.program.id === found.program.id)?.overrides);
    expect((await overrides())?.find((row) => row.id === ids.override_id)).toMatchObject({
      proposal_id: out.proposal.id,
      deleted_at: null,
    });
    const undoId = newId("chg", ChangeID);
    const undone = await post(`/v1/changes/${ids.change_id}/undo`, { change_id: undoId });
    expect(UndoResult.parse(await undone.json()).change_id).toBe(undoId);
    const resent = await post(`/v1/changes/${ids.change_id}/undo`, { change_id: undoId });
    expect(resent.status).toBe(200);
    expect((await overrides())?.find((row) => row.id === ids.override_id)?.deleted_at).not.toBeNull();
  });

  it("logs a rejection under the phone's change id", async () => {
    const found = await freshActive();
    const mcp = mcpAs(database.deps, await connectAi(database.deps, athleteId));
    const out = okOf(
      await mcp.call("propose_session_adjustment", {
        date: "2026-12-17",
        day_key: found.version.days[0]?.day_key,
        changes: [{ op: "scale_load", pct: -10 }],
        ...write(),
      }),
      program.ProposeSessionAdjustmentOutput,
    );
    const changeId = newId("chg", ChangeID);
    expect((await post(`/v1/proposals/${out.proposal.id}/reject`, { note: null, change_id: changeId })).status).toBe(
      200,
    );
    expect((await change(changeId))?.entityId).toBe(out.proposal.id);
  });
});
