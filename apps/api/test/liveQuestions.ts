// What the UI tests on a live server ask it for beside the app's own requests:
// a test lifter's training, an AI's work, and what the account and the phone
// each hold. LiveMonthTests asks about whoever signed in last; LifterChecksTests
// names one of the test lifters, whose copies here sign in as <name>@example.com.
import { randomUUID } from "node:crypto";
import type { AthleteID } from "@topset/schema/ids.ts";
import { addDays } from "@topset/training/weeks.ts";
import { and, count, eq, inArray, isNull } from "drizzle-orm";
import { athletes } from "../src/db/athletes.ts";
import { sessionExercises, sessions, sets } from "../src/db/sessions.ts";
import { DEMO_LIFTERS, reseedDemoLifter } from "../scripts/seeds/demo.ts";
import { athleteIdForUser } from "../src/services/auth.ts";
import { userCaller } from "../src/services/caller.ts";
import type { Deps } from "../src/services/caller.ts";
import { friendIdsOf } from "../src/services/friendships.ts";
import { getFriendLink } from "../src/services/friendLinks.ts";
import { saveProgram } from "../src/services/programUpload.ts";
import type { LiveAccounts } from "./liveAccounts.ts";
import { connectLiveAi, sendCoachProgram } from "./liveMonthCoach.ts";
import { phoneHolds } from "./livePhone.ts";
import { newProgramUpload, seededDays } from "./programUploads.ts";

export type Question = (name?: string) => unknown;

/** The lift an AI adds with the old workout: one no test lifter's own program holds. */
const OLD_LIFT = "landmine-press";

const emailOf = (name: string) => `${name}@example.com`;

/** Every finished workout and logged set the account holds. */
async function accountHolds(deps: Deps, athleteId: AthleteID) {
  const kept = await deps.db
    .select({ id: sessions.id })
    .from(sessions)
    .where(and(eq(sessions.athleteId, athleteId), eq(sessions.status, "completed"), isNull(sessions.deletedAt)));
  const ids = kept.map((row) => row.id);
  const [logged] = await deps.db
    .select({ sets: count() })
    .from(sets)
    .innerJoin(
      sessionExercises,
      and(eq(sessionExercises.athleteId, sets.athleteId), eq(sessionExercises.id, sets.sessionExerciseId)),
    )
    .where(and(eq(sets.athleteId, athleteId), inArray(sessionExercises.sessionId, ids)));
  return { workouts: ids.length, sets: logged?.sets ?? 0 };
}

/** An AI adds a workout from two months ago. What comes back has the same AI take it away again. */
async function logOldWorkout(deps: Deps, athleteId: AthleteID): Promise<() => Promise<boolean>> {
  const ai = await connectLiveAi(deps, athleteId);
  const logged = await ai.call("log_session", {
    date: addDays(deps.now().toISOString().slice(0, 10), -60),
    name: "Hotel gym",
    exercises: [{ exercise_id: OLD_LIFT, sets: [{ load_lb: 70, reps: 12, rpe: 8 }] }],
    reason: "The workout from your notebook.",
    idempotency_key: randomUUID(),
  });
  const change = logged.structuredContent?.change_id;
  if (typeof change !== "string") {
    throw new TypeError(logged.content[0]?.text ?? "The workout wasn't logged");
  }
  return async () => {
    const undone = await ai.call("revert_change", {
      change_id: change,
      reason: "It wasn't yours.",
      idempotency_key: randomUUID(),
    });
    return undone.isError !== true;
  };
}

/** Today a new program takes over from the one running, then an AI asks about the one before. */
async function lastProgram(deps: Deps, athleteId: AthleteID): Promise<unknown> {
  const lifter = userCaller(athleteId);
  const days = await seededDays(deps, lifter);
  const next = { ...newProgramUpload(days, "active"), started_on: deps.now().toISOString().slice(0, 10) };
  const refused = await saveProgram(deps, lifter, next);
  if (refused !== null) {
    throw new TypeError(JSON.stringify(refused));
  }
  const ai = await connectLiveAi(deps, athleteId);
  const answer = await ai.call("get_training_summary", { period: "last_block" });
  const { period, program, adherence, bests } = answer.structuredContent ?? {};
  return { period, program, adherence, bests, error: answer.isError === true ? answer.content[0]?.text : null };
}

export function liveQuestions(deps: Deps, accounts: LiveAccounts): Readonly<Record<string, Question>> {
  /** How to take each lifter's old workout away again. */
  const oldWorkouts = new Map<AthleteID, () => Promise<boolean>>();
  const idOf = (name?: string): AthleteID => {
    const user = name === undefined ? accounts.latest : accounts.user(emailOf(name));
    if (user === null) {
      throw new Error("Nobody has signed in yet");
    }
    return athleteIdForUser(user.id);
  };
  return {
    held: async () => {
      const rows = await deps.db.select().from(sessions);
      return rows.map((row) => ({ id: row.id, name: row.name, started_at: row.startedAt, deleted_at: row.deletedAt }));
    },
    coach: async (name) => sendCoachProgram(deps, idOf(name)),
    seed: async (name = "") => {
      const lifter = DEMO_LIFTERS.find((demo) => demo.name.toLowerCase() === name);
      if (lifter === undefined) {
        throw new Error(`No test lifter is called ${name}`);
      }
      await reseedDemoLifter(deps, lifter, { athleteId: idOf(name), today: deps.now().toISOString().slice(0, 10) });
      return accountHolds(deps, idOf(name));
    },
    account: async (name) => accountHolds(deps, idOf(name)),
    phone: phoneHolds,
    end: (name = "") => {
      accounts.end(emailOf(name));
      return "ended";
    },
    old: async (name) => {
      oldWorkouts.set(idOf(name), await logOldWorkout(deps, idOf(name)));
      return accountHolds(deps, idOf(name));
    },
    takeBack: async (name) => {
      const undone = await oldWorkouts.get(idOf(name))?.();
      return { undone: undone === true, ...(await accountHolds(deps, idOf(name))) };
    },
    link: async (name) => getFriendLink(deps, userCaller(idOf(name))),
    friends: async (name) => {
      const ids = await friendIdsOf(deps, userCaller(idOf(name)));
      return deps.db.select({ name: athletes.displayName }).from(athletes).where(inArray(athletes.id, ids));
    },
    lastProgram: async (name) => lastProgram(deps, idOf(name)),
  };
}
