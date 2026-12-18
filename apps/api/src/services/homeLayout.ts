// The lifter's Home layout and goals. Only the lifter writes them, from the
// phone's outbox; AIs read them through get_home_context and never move a
// widget.
import { and, asc, eq, isNull } from "drizzle-orm";
import { DEFAULT_CADENCES } from "@topset/schema/home.ts";
import type { HomeLayout, HomeLayoutSpec } from "@topset/schema/home.ts";
import type { LifterGoal, LifterGoalSpec } from "@topset/schema/lifterGoal.ts";
import { goals, homeLayouts } from "../db/home.ts";
import type { Caller, Deps } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import { loadText, setLine } from "./display.ts";
import { instantOrNull, metaOf, writeMeta } from "./rows.ts";

type GoalRow = typeof goals.$inferSelect;

export async function getHomeLayout(deps: Deps, caller: Caller): Promise<HomeLayout | null> {
  const [row] = await deps.db.select().from(homeLayouts).where(eq(homeLayouts.athleteId, caller.athleteId));
  if (row === undefined) {
    return null;
  }
  return {
    athlete_id: row.athleteId,
    items: row.items,
    edited_at: instantOrNull(row.editedAt),
    cadences: row.cadences,
    updated_at: row.updatedAt.toISOString(),
  };
}

/** The cadences the lifter chose, or the defaults before the phone sent a layout. */
export async function cadencesOf(deps: Deps, caller: Caller) {
  const layout = await getHomeLayout(deps, caller);
  return { layout, cadences: layout?.cadences ?? [...DEFAULT_CADENCES] };
}

/** Replaces the layout whole. Idempotent: the same spec twice stores the same row. */
export async function putHomeLayout(deps: Deps, caller: Caller, spec: HomeLayoutSpec): Promise<void> {
  const now = deps.now();
  const values = {
    items: spec.items,
    editedAt: spec.edited_at === null ? null : new Date(spec.edited_at),
    cadences: [...new Set(spec.cadences)],
  };
  await deps.db
    .insert(homeLayouts)
    .values({ ...writeMeta(caller, now), ...values })
    .onConflictDoUpdate({
      target: [homeLayouts.athleteId],
      set: { ...values, updatedAt: now, updatedBy: caller.actor },
    });
}

function toGoal(row: GoalRow): LifterGoal {
  return {
    id: row.id,
    ...metaOf(row),
    target: row.target,
    by: row.by,
    status: row.status,
    reached_at: instantOrNull(row.reachedAt),
  };
}

export async function listGoals(deps: Deps, caller: Caller): Promise<LifterGoal[]> {
  const rows = await deps.db
    .select()
    .from(goals)
    .where(and(eq(goals.athleteId, caller.athleteId), isNull(goals.deletedAt)))
    .orderBy(asc(goals.createdAt), asc(goals.id));
  return rows.map(toGoal);
}

export async function putGoal(deps: Deps, caller: Caller, spec: LifterGoalSpec): Promise<void> {
  const now = deps.now();
  const values = {
    target: spec.target,
    by: spec.by,
    status: spec.status,
    reachedAt: spec.reached_at === null ? null : new Date(spec.reached_at),
  };
  await deps.db
    .insert(goals)
    .values({ id: spec.id, ...writeMeta(caller, now), ...values })
    .onConflictDoUpdate({
      target: [goals.athleteId, goals.id],
      set: { ...values, updatedAt: now, updatedBy: caller.actor },
    });
}

/** "Squat 315 lb", "Squat 260 × 5", "Bodyweight 180 lb". */
export function goalDisplay(target: LifterGoal["target"]): string {
  switch (target.kind) {
    case "e1rm": {
      return `${exerciseById(target.exercise_id)?.name ?? target.exercise_id} ${loadText(target.load_lb)}`;
    }
    case "lift_set": {
      const set = setLine({ load_lb: target.load_lb, reps: target.reps, rpe: null });
      return `${exerciseById(target.exercise_id)?.name ?? target.exercise_id} ${set}`;
    }
    case "bodyweight": {
      return `Bodyweight ${loadText(target.load_lb)}`;
    }
  }
}
