// Proposals through MCP: an AI drafts, the lifter decides in the app, and
// either side can undo. Every draft is attributed, idempotent and checked.
import { ListChangesInput, ListChangesOutput } from "@topset/schema/mcp/readHistory.ts";
import * as program from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import type { Caller } from "../src/services/caller.ts";
import { listChanges } from "../src/services/changeLog.ts";
import { acceptProposal, rejectProposal } from "../src/services/decideProposal.ts";
import { isFailure } from "../src/services/failures.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { listProposals } from "../src/services/proposalList.ts";
import { undoChange } from "../src/services/revertChange.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";
import { PROGRAM_SPEC as SPEC } from "./programSpec.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);
const lifter = userCaller(athleteId);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const connect = async (options: Parameters<typeof connectAi>[2] = {}) => connectAi(database.deps, athleteId, options);
const as = (caller: Caller) => mcpAs(database.deps, caller);

async function activeVersion() {
  const found = await getActiveProgram(database.deps, lifter);
  if (found === null) {
    throw new Error("The seed has an active program");
  }
  return found;
}

describe("validate_program", () => {
  it("passes a sound program and assigns its keys", async () => {
    const out = okOf(
      await as(await connect()).call("validate_program", { program: SPEC }),
      program.ValidateProgramOutput,
    );
    expect(out.valid).toBe(true);
    expect(Object.values(out.normalized.keys_assigned)).toContain("day-a");
  });

  it("names an unknown exercise with a fix", async () => {
    const day = SPEC.days[0];
    const bad = {
      ...SPEC,
      days: [{ ...day, prescriptions: [{ ...day?.prescriptions[0], exercise_id: "squat-thing" }] }],
    };
    const out = okOf(
      await as(await connect()).call("validate_program", { program: bad }),
      program.ValidateProgramOutput,
    );
    expect(out.valid).toBe(false);
    expect(out.errors.map((error) => error.code)).toContain("unknown_exercise");
  });
});

describe("propose_program", () => {
  it("leaves a pending draft, replays a repeated key, and replaces its own earlier draft", async () => {
    const mcp = as(await connect());
    const args = { program: SPEC, ...write() };
    const first = okOf(await mcp.call("propose_program", args), program.ProposeProgramOutput);
    expect(first.status).toBe("pending");
    expect(first.proposal.title).toBe(SPEC.name);
    expect(first.app_link).toBe(`https://mcp.gettopset.app/open/proposals/${first.proposal.id}`);
    const replay = okOf(await mcp.call("propose_program", args), program.ProposeProgramOutput);
    expect(replay.proposal.id).toBe(first.proposal.id);
    const reused = okOf(await mcp.call("propose_program", { ...args, title: "Another" }), program.ProposeProgramOutput);
    expect(reused.warnings.at(-1)).toContain("used before with different input");
    const named = { program: SPEC, title: "Strength block 2", ...write() };
    const titled = okOf(await mcp.call("propose_program", named), program.ProposeProgramOutput);
    expect(titled.proposal.title).toBe("Strength block 2");
    const second = okOf(await mcp.call("propose_program", { program: SPEC, ...write() }), program.ProposeProgramOutput);
    const statuses = (await listProposals(database.deps, lifter, { status: "all" })).filter((p) =>
      [first.proposal.id, second.proposal.id].includes(p.id),
    );
    expect(statuses.map((p) => [p.id, p.status])).toEqual(
      expect.arrayContaining([
        [first.proposal.id, "superseded"],
        [second.proposal.id, "pending"],
      ]),
    );
  });

  it("refuses words that break the voice guide", async () => {
    const mcp = as(await connect());
    const error = errorOf(
      await mcp.call("propose_program", { program: SPEC, ...write("Crush it with 100 kg!") }),
      "lint_failed",
    );
    expect(error.details).toHaveProperty("spans");
  });

  it("is hidden from a connection without program:propose", async () => {
    const mcp = as(await connect({ scopes: ["training:read"] }));
    expect((await mcp.listTools()).map((tool) => tool.name)).not.toContain("propose_program");
    errorOf(await mcp.call("propose_program", { program: SPEC, ...write() }), "scope_missing");
  });
});

describe("propose_program_change", () => {
  it("refuses a stale base version, and once accepted and undone leaves version 3 with the old content", async () => {
    const found = await activeVersion();
    const mcp = as(await connect());
    const change = {
      program_id: found.program.id,
      title: "Dumbbell bench for a shoulder",
      changes: [{ op: "swap_exercise", slot_key: "upper-a.1", exercise_id: "dumbbell-bench-press" }],
    };
    errorOf(await mcp.call("propose_program_change", { ...change, base_version: 9, ...write() }), "stale_base_version");
    const out = okOf(
      await mcp.call("propose_program_change", { ...change, base_version: found.version.number, ...write() }),
      program.ProposeProgramChangeOutput,
    );
    expect(out.diff.items[0]).toMatchObject({ kind: "swapped", slot_key: "upper-a.1" });
    const accepted = await acceptProposal(database.deps, lifter, { id: out.proposal.id });
    if (isFailure(accepted)) {
      throw new Error(accepted.error.message);
    }
    const after = await activeVersion();
    expect(after.version.number).toBe(found.version.number + 1);
    expect(after.version.days[0]?.prescriptions[0]?.exercise_id).toBe("dumbbell-bench-press");
    const log = ListChangesOutput.parse(
      await listChanges(database.deps, lifter, ListChangesInput.parse({ author: "lifter" })),
    );
    const decision = log.changes.find((row) => row.action === "proposal.decided");
    if (decision === undefined) {
      throw new Error("Accepting logs a decision");
    }
    const undone = await undoChange(database.deps, lifter, { id: decision.id });
    if (isFailure(undone)) {
      throw new Error(undone.error.message);
    }
    const restored = await activeVersion();
    expect(restored.version.number).toBe(found.version.number + 2);
    expect(restored.version.days[0]?.prescriptions[0]?.exercise_id).toBe("barbell-bench-press");
  });
});

describe("propose_session_adjustment", () => {
  const adjustment = { date: "2026-12-15", changes: [{ op: "scale_load", pct: -10 }] };

  it("waits for the lifter, and expires with the day", async () => {
    const out = okOf(
      await as(await connect()).call("propose_session_adjustment", { ...adjustment, ...write() }),
      program.ProposeSessionAdjustmentOutput,
    );
    expect(out.status).toBe("pending");
    expect(out.proposal.title).toContain("Lower A");
    expect(Date.parse(out.expires_at)).toBeGreaterThan(Date.parse("2026-12-16T05:00:00Z"));
    const rejected = await rejectProposal(database.deps, lifter, { id: out.proposal.id, note: "Feeling fine" });
    expect(isFailure(rejected)).toBe(false);
  });

  it("is accepted at once when the lifter turned on auto-accept for this AI", async () => {
    const mcp = as(await connect({ autoAccept: "session_adjustments" }));
    const out = okOf(
      await mcp.call("propose_session_adjustment", { ...adjustment, ...write() }),
      program.ProposeSessionAdjustmentOutput,
    );
    expect(out.status).toBe("accepted");
  });

  it("refuses a day that has passed", async () => {
    const mcp = as(await connect());
    const error = errorOf(
      await mcp.call("propose_session_adjustment", { ...adjustment, date: "2026-12-14", ...write() }),
      "invalid_input",
    );
    expect(error.message).toBe("2026-12-14 has passed.");
  });
});

describe("withdraw_proposal", () => {
  it("lets only the connection that proposed it withdraw it", async () => {
    const owner = as(await connect());
    const out = okOf(await owner.call("propose_program", { program: SPEC, ...write() }), program.ProposeProgramOutput);
    const other = as(await connect({ name: "ChatGPT" }));
    const reason = "Changed my mind about this";
    errorOf(await other.call("withdraw_proposal", { proposal_id: out.proposal.id, reason }), "not_owner");
    const withdrawn = okOf(
      await owner.call("withdraw_proposal", { proposal_id: out.proposal.id, reason }),
      program.WithdrawProposalOutput,
    );
    expect(withdrawn.status).toBe("withdrawn");
  });
});
