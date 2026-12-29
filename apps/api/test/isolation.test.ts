// One athlete can never read or write another's data. Ana
// and Ben are seeded identically, so they even share row ids; every read and
// write below is made as one of them against the other's rows.
import { sql } from "drizzle-orm";
import { ExerciseID, NoteID, SessionExerciseID, SessionID, SetID } from "@topset/schema/ids.ts";
import type { Session } from "@topset/schema/log.ts";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { sets } from "../src/db/sessions.ts";
import { getAthlete } from "../src/services/athletes.ts";
import { exerciseProgress } from "../src/services/exerciseProgress.ts";
import { searchExercises } from "../src/services/exerciseSearch.ts";
import { userCaller } from "../src/services/caller.ts";
import { newId } from "../src/services/ids.ts";
import { deleteSession, saveSession } from "../src/services/logSession.ts";
import { saveMetrics } from "../src/services/metrics.ts";
import { addNote, listNotes } from "../src/services/notes.ts";
import { programView } from "../src/services/programView.ts";
import { getActiveProgram } from "../src/services/programs.ts";
import { readinessReport } from "../src/services/readiness.ts";
import { sessionHistory } from "../src/services/sessionHistory.ts";
import { getSession, listSessions } from "../src/services/sessions.ts";
import { summarizeTraining } from "../src/services/trainingSummary.ts";
import { seededAthleteId } from "../scripts/seeds/build.ts";
import { seedWeek3 } from "../scripts/seeds/week3.ts";
import { createTestDatabase } from "./database.ts";
import type { TestDatabase } from "./database.ts";

let database: TestDatabase;
const ana = userCaller(seededAthleteId(1));
const ben = userCaller(seededAthleteId(2));
const ALL = { from: "2026-01-01", to: "2026-12-31" };
let anaOnly: Session;
/** Ana squats 405 × 5 before the seed starts, so the tests that list her newest sessions never meet it. */
let anaSquat: Session;

beforeAll(async () => {
  database = await createTestDatabase();
  await seedWeek3(database.deps, { id: ana.athleteId, name: "Ana" });
  await seedWeek3(database.deps, { id: ben.athleteId, name: "Ben" });
  const [template] = await listSessions(database.deps, ana, ALL);
  if (template === undefined) {
    throw new Error("week3 seeds sessions");
  }
  anaOnly = { ...template, id: newId("ses", SessionID), local_date: "2026-12-15", exercises: [] };
  await saveSession(database.deps, ana, anaOnly);
  const [entry] = template.exercises;
  if (entry === undefined) {
    throw new Error("week3 seeds exercises");
  }
  anaSquat = {
    ...anaOnly,
    id: newId("ses", SessionID),
    local_date: "2026-11-02",
    exercises: [
      {
        ...entry,
        id: newId("sex", SessionExerciseID),
        exercise_id: ExerciseID.parse("back-squat"),
        sets: entry.sets.map((set) =>
          Object.assign(structuredClone(set), { id: newId("set", SetID), load_lb: 405, reps: 5 }),
        ),
      },
    ],
  };
  await saveSession(database.deps, ana, anaSquat);
});

afterAll(async () => database.drop());

/** A session only Ana has, made fresh so a test never depends on what another test wrote. */
async function freshAnaSession(): Promise<Session> {
  const session = { ...anaOnly, id: newId("ses", SessionID) };
  await saveSession(database.deps, ana, session);
  return session;
}

describe("reads", () => {
  it("returns only the caller's athlete, sessions and program", async () => {
    expect((await getAthlete(database.deps, ben))?.display_name).toBe("Ben");
    const owners = (await listSessions(database.deps, ben, ALL)).map((session) => session.athlete_id);
    expect(new Set(owners)).toEqual(new Set([ben.athleteId]));
    expect((await getActiveProgram(database.deps, ben))?.program.athlete_id).toBe(ben.athleteId);
  });

  it("does not find another athlete's session by id", async () => {
    expect(await getSession(database.deps, ben, anaOnly.id)).toBeNull();
  });

  it("does not list another athlete's notes on the same target", async () => {
    const target = { type: "session", id: anaOnly.id } as const;
    await addNote(database.deps, ana, { target, kind: "note", body: "Ana's note" });
    expect(await listNotes(database.deps, ben, target)).toEqual([]);
    expect(NoteID.safeParse((await listNotes(database.deps, ana, target))[0]?.id).success).toBe(true);
  });
});

describe("MCP reads", () => {
  const squat = ExerciseID.parse("back-squat");

  it("never show another athlete's sessions, lifts or records", async () => {
    const sessions = await sessionHistory(database.deps, ben, {
      period: { from: "2026-11-02", to: "2026-11-02" },
      detail: "summary",
      limit: 50,
    });
    expect("sessions" in sessions && sessions.sessions.map((s) => s.id)).not.toContain(anaSquat.id);
    const progress = await exerciseProgress(database.deps, ben, { exercise_id: squat, weeks: 12 });
    expect("prs" in progress && progress.prs.load?.value_lb).toBe(265);
    const summary = await summarizeTraining(database.deps, ben, {
      period: "this_week",
      compare_to: "prior_period",
      volume_by: "group",
      series: false,
    });
    expect("lifts" in summary && summary.lifts.map((lift) => lift.exercise.id)).not.toContain(squat);
    const search = await searchExercises(database.deps, ben, { query: "back squat", available_only: true, limit: 1 });
    expect(search.results[0]?.last_done?.date).toBe("2026-12-08");
  });

  it("read only the caller's program and readiness", async () => {
    const view = await programView(database.deps, ben, { detail: "outline" });
    expect("program" in view && view.program.id).toBe((await getActiveProgram(database.deps, ben))?.program.id);
    expect((await readinessReport(database.deps, ben, { days: 7 })).days).toHaveLength(6);
  });
});

describe("writes", () => {
  it("stores metrics under the caller only: Ana's HRV never moves Ben's readiness", async () => {
    const before = await readinessReport(database.deps, ben, { days: 1 });
    const metric = { type: "hrv_ms", value: 5, measured_at: "2026-12-15T07:00:00Z", local_date: "2026-12-15" } as const;
    await saveMetrics(database.deps, ana, {
      provider: "apple_health",
      metrics: [{ ...metric, external_id: "hrv_ms:2026-12-15" }],
    });
    expect((await readinessReport(database.deps, ben, { days: 1 })).today).toEqual(before.today);
  });

  it("cannot delete another athlete's session", async () => {
    const session = await freshAnaSession();
    expect(await deleteSession(database.deps, ben, session.id)).toBe(false);
    expect((await getSession(database.deps, ana, session.id))?.deleted_at).toBeNull();
  });

  it("stores a session sent with another athlete's ids and owner as the caller's own", async () => {
    const session = await freshAnaSession();
    await saveSession(database.deps, ben, { ...session, note: "Ben was here" });
    expect((await getSession(database.deps, ana, session.id))?.note).toBeNull();
    expect((await getSession(database.deps, ben, session.id))?.athlete_id).toBe(ben.athleteId);
  });

  it("deleting a shared id touches only the caller's row", async () => {
    const bens = new Set((await listSessions(database.deps, ben, ALL)).map((session) => session.id));
    const shared = (await listSessions(database.deps, ana, ALL)).find((session) => bens.has(session.id));
    if (shared === undefined) {
      throw new Error("week3 seeds Ana and Ben with the same session ids");
    }
    expect(await deleteSession(database.deps, ana, shared.id)).toBe(true);
    expect(await getSession(database.deps, ben, shared.id)).not.toBeNull();
  });
});

describe("the database itself", () => {
  it("refuses a set that points at another athlete's exercise", async () => {
    const seeded = (await listSessions(database.deps, ana, ALL)).find((session) => session.exercises.length > 0);
    const [template] = seeded?.exercises ?? [];
    if (template === undefined) {
      throw new Error("week3 seeds exercises");
    }
    const exercise = { ...template, id: newId("sex", SessionExerciseID), sets: [] };
    await saveSession(database.deps, ana, { ...anaOnly, id: newId("ses", SessionID), exercises: [exercise] });
    const insert = database.deps.db.insert(sets).values({
      id: newId("set", SetID),
      athleteId: ben.athleteId,
      createdBy: ben.actor,
      updatedBy: ben.actor,
      sessionExerciseId: exercise.id,
      position: 1,
      type: "working",
      completedAt: new Date(),
      loggedVia: "row",
    });
    // 23503: foreign_key_violation.
    await expect(insert).rejects.toMatchObject({ cause: { code: "23503" } });
  });

  it("keys every table by athlete: athlete_id first in every primary key", async () => {
    const rows = await database.deps.db.execute<{ table_name: string; first: string | null }>(sql`
      select t.table_name, (
        select k.column_name from information_schema.key_column_usage k
        join information_schema.table_constraints c using (constraint_schema, constraint_name)
        where c.constraint_type = 'PRIMARY KEY' and k.table_schema = 'topset' and k.table_name = t.table_name
        order by k.ordinal_position limit 1
      ) as first
      from information_schema.tables t where t.table_schema = 'topset' order by t.table_name`);
    const byItself = new Set(["athletes", "early_access"]); // early_access: emails of people with no account
    const keyed = [...rows].map((row) => [row.table_name, row.first === "athlete_id" || byItself.has(row.table_name)]);
    expect(keyed.filter(([, ok]) => ok !== true)).toEqual([]);
    expect(keyed).toHaveLength(50);
  });
});
