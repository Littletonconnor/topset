// A logged session's totals for get_sessions: tonnage, minutes trained and the
// sets its program day planned.
import type { Session } from "@topset/schema/log.ts";
import { setTonnage } from "@topset/training/sets.ts";
import { exerciseById } from "./catalog.ts";
import type { VersionLabel } from "./programs.ts";

/** Pounds lifted, as the training math counts them. */
export function tonnageOf(session: Session): number {
  let total = 0;
  for (const entry of session.exercises) {
    const exercise = exerciseById(entry.exercise_id);
    if (exercise === undefined) {
      continue;
    }
    for (const set of entry.sets) {
      total += setTonnage(set, exercise, session.bodyweight_lb);
    }
  }
  return Math.round(total);
}

/** Minutes from start to end, pauses taken out; null without both times. */
export function minutesOf(session: Session): number | null {
  if (session.started_at === null || session.ended_at === null) {
    return null;
  }
  return Math.round((Date.parse(session.ended_at) - Date.parse(session.started_at)) / 60_000 - session.paused_s / 60);
}

/** Sets the session's program day planned; null for an unplanned session. */
export function plannedSets(session: Session, version: VersionLabel | undefined): number | null {
  const day = version?.days.find((d) => d.day_key === session.day_key);
  return day === undefined ? null : day.prescriptions.reduce((total, slot) => total + slot.sets, 0);
}
