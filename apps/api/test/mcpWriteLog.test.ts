// Direct writes through MCP: notes, workouts logged away from the app and
// saved reports. Each lands at once, shows in the change log, and the AI that
// wrote it can revert it.
import { ListChangesOutput, ListReportsOutput } from "@topset/schema/mcp/readHistory.ts";
import * as log from "@topset/schema/mcp/writeLog.ts";
import { ProposeSessionAdjustmentOutput } from "@topset/schema/mcp/writeProgram.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { userCaller } from "../src/services/caller.ts";
import { ReportFigures } from "../src/services/reportFigureShape.ts";
import type { Caller } from "../src/services/caller.ts";
import { savedReports } from "../src/services/savedReports.ts";
import { WRITES_PER_MINUTE } from "../src/services/rateLimits.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { connectAi, errorOf, okOf, write } from "./aiConnection.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";
import { mcpAs } from "./mcpClient.ts";

let database: TestDatabase;
const athleteId = seededAthleteId(1);

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: athleteId, name: "Sam" });
});

afterAll(async () => database.drop());

const connect = async (options: Parameters<typeof connectAi>[2] = {}) => connectAi(database.deps, athleteId, options);
const as = (caller: Caller) => mcpAs(database.deps, caller);

const NOTE = { target: { type: "exercise", id: "back-squat" }, kind: "note", body: "Brace before the descent." };

const REPORT = {
  kind: "weekly",
  period: "last_week",
  headline: "Week 2 done in full, every lift up",
  lifts: [{ exercise_id: "back-squat", comment: "Moved up again at the same effort." }],
  next: "Same plan this week; add a set to rows if they feel easy.",
};

describe("add_note and revert_change", () => {
  it("lands a note, lists it as this connection's, and reverts it once", async () => {
    const mcp = as(await connect());
    const note = okOf(await mcp.call("add_note", { ...NOTE, ...write() }), log.AddNoteOutput);
    expect(note.status).toBe("saved");
    const changes = okOf(await mcp.call("list_changes", { author: "me" }), ListChangesOutput);
    expect(changes.changes[0]).toMatchObject({ id: note.change_id, action: "note.added", yours: true });
    const reverted = okOf(
      await mcp.call("revert_change", { change_id: note.change_id, ...write() }),
      log.RevertChangeOutput,
    );
    expect(reverted.result.display).toBe("The note is deleted.");
    const again = errorOf(await mcp.call("revert_change", { change_id: note.change_id, ...write() }), "not_allowed");
    expect(again.message).toBe("That change is already undone.");
  });

  it("refuses to revert another connection's change", async () => {
    const note = okOf(await as(await connect()).call("add_note", { ...NOTE, ...write() }), log.AddNoteOutput);
    const other = as(await connect({ name: "ChatGPT" }));
    const error = errorOf(await other.call("revert_change", { change_id: note.change_id, ...write() }), "not_owner");
    expect(error.message).toBe("Claude made that change, not this connection.");
  });

  it(`allows ${WRITES_PER_MINUTE} writes a minute, even sent at once, then asks the AI to wait`, async () => {
    const mcp = as(await connect());
    const calls = Array.from({ length: WRITES_PER_MINUTE + 3 }, async () =>
      mcp.call("add_note", { ...NOTE, ...write() }),
    );
    const results = await Promise.all(calls);
    expect(results.filter((result) => result.isError !== true)).toHaveLength(WRITES_PER_MINUTE);
    const error = errorOf(await mcp.call("add_note", { ...NOTE, ...write() }), "rate_limited");
    expect(error.details).toHaveProperty("retry_after_s");
  });
});

describe("log_session", () => {
  const SESSION = {
    date: "2026-12-12",
    name: "Hotel gym",
    exercises: [{ exercise_id: "goblet-squat", sets: [{ load_lb: 70, reps: 12, rpe: 8 }] }],
  };

  it("needs log:write, which is off unless the lifter grants it", async () => {
    const mcp = as(await connect({ scopes: ["training:read", "program:propose", "notes:write"] }));
    const error = errorOf(await mcp.call("log_session", { ...SESSION, ...write() }), "scope_missing");
    expect(error.message).toContain("log:write");
  });

  it("logs a workout that counts toward nothing unplanned, and can be reverted", async () => {
    const mcp = as(await connect());
    const out = okOf(await mcp.call("log_session", { ...SESSION, ...write() }), log.LogSessionOutput);
    expect(out.status).toBe("logged");
    expect(out.session.counts_toward_program).toBe(false);
    expect(out.session.lines).toEqual(["Goblet Squat 70 × 12 @ 8"]);
    const reverted = okOf(
      await mcp.call("revert_change", { change_id: out.change_id, ...write() }),
      log.RevertChangeOutput,
    );
    expect(reverted.result.display).toBe("The logged workout is deleted.");
  });

  it("counts a rest-pause set's mini sets as part of it", async () => {
    const mcp = as(await connect());
    const sets = [{ load_lb: 70, reps: 12, rpe: 9 }, ...[4, 3].map((reps) => ({ load_lb: 70, reps, type: "mini" }))];
    const restPause = { ...SESSION, exercises: [{ exercise_id: "goblet-squat", sets }] };
    const out = okOf(await mcp.call("log_session", { ...restPause, ...write() }), log.LogSessionOutput);
    expect(out.session.display).toBe("Hotel gym · 1 set");
    expect(out.session.lines[0]).toContain("12+4+3");
  });

  it("refuses a date in the future", async () => {
    const error = errorOf(
      await as(await connect()).call("log_session", { ...SESSION, date: "2026-12-20", ...write() }),
      "invalid_input",
    );
    expect(error.message).toContain("2026-12-20 must be today or earlier");
  });
});

describe("save_report and list_reports", () => {
  it("saves a finished week's report with the server's figures, and lists it", async () => {
    const mcp = as(await connect());
    const out = okOf(await mcp.call("save_report", { ...REPORT, ...write() }), log.SaveReportOutput);
    expect(out.status).toBe("saved");
    expect(out.report.period).toEqual({ from: "2026-12-07", to: "2026-12-13" });
    const figures = ReportFigures.parse(out.figures);
    expect(figures.tiles.map((tile) => tile.label)).toEqual(["Workouts", "Sets", "Bests"]);
    expect(figures.author).toBe("Claude");
    const [squat] = figures.lifts;
    expect(squat?.exercise).toEqual({ id: "back-squat", name: "Back Squat" });
    expect(squat?.e1rm_by_week.map((week) => week.week_of)).toEqual([
      "2026-11-02",
      "2026-11-09",
      "2026-11-16",
      "2026-11-23",
      "2026-11-30",
      "2026-12-07",
    ]);
    expect(squat?.e1rm_lb).toBe(squat?.e1rm_by_week.at(-1)?.e1rm_lb);
    expect(figures.weeks).toBeNull();
    const listed = okOf(await mcp.call("list_reports", {}), ListReportsOutput);
    expect(listed.reports.map((report) => report.id)).toContain(out.report.id);
    // The phone reads the same report whole, under its note's id, and only what is newer next time.
    const lifter = userCaller(athleteId);
    const saved = (await savedReports(database.deps, lifter, null)).find((entry) => entry.report_id === out.report.id);
    expect(saved).toMatchObject({ id: out.note_id, author: "Claude", kind: "weekly" });
    expect(saved?.sections.headline).toBe(REPORT.headline);
    const later = await savedReports(database.deps, lifter, new Date(saved?.created_at ?? 0));
    expect(later.map((entry) => entry.report_id)).not.toContain(out.report.id);
  });

  it("only shows the report when the lifter turned off saving for this AI", async () => {
    const mcp = as(await connect({ saveReports: false }));
    const out = okOf(await mcp.call("save_report", { ...REPORT, ...write() }), log.SaveReportOutput);
    expect(out.status).toBe("shown");
    expect(out.note_id).toBeNull();
  });

  it("refuses a week that hasn't ended, and a lift not trained in it", async () => {
    const mcp = as(await connect());
    const open = errorOf(await mcp.call("save_report", { ...REPORT, period: "this_week", ...write() }), "period_open");
    expect(open.message).toContain("hasn't ended");
    const untrained = [{ exercise_id: "lat-pulldown", comment: "Not trained this week at all." }];
    const unknown = errorOf(await mcp.call("save_report", { ...REPORT, lifts: untrained, ...write() }), "unknown_lift");
    expect(unknown.details?.trained).toContainEqual({ id: "back-squat", name: "Back Squat" });
  });
});

describe("save_report with a proposal", () => {
  it("carries the attached proposal as the report's card", async () => {
    const mcp = as(await connect());
    const adjustment = { date: "2026-12-17", changes: [{ op: "scale_load", pct: -10 }] };
    const drafted = okOf(
      await mcp.call("propose_session_adjustment", { ...adjustment, ...write() }),
      ProposeSessionAdjustmentOutput,
    );
    const out = okOf(
      await mcp.call("save_report", { ...REPORT, proposal_id: drafted.proposal.id, ...write() }),
      log.SaveReportOutput,
    );
    expect(ReportFigures.parse(out.figures).proposal).toEqual({
      id: drafted.proposal.id,
      title: drafted.proposal.title,
      context: "Session adjustment · waiting for Sam",
      status: "pending",
    });
  });
});
