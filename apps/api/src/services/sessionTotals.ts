// A logged session's totals for get_sessions: minutes trained and the sets its
// program day planned. Never tonnage: volume is hard sets.
import type { Session } from "@topset/schema/log.ts";
import type { VersionLabel } from "./programs.ts";
import { writtenDay } from "./programWeeks.ts";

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
  return day === undefined
    ? null
    : writtenDay(day, session.week).prescriptions.reduce((total, slot) => total + slot.sets, 0);
}
