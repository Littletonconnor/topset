// The lifter's settings, sent whole from the phone. One row per athlete: a
// phone that reinstalls and mints a new settings id replaces the old row
// rather than adding a second one.
import { and, eq, isNull, sql } from "drizzle-orm";
import type { Settings, SettingsSpec } from "@topset/schema/athlete.ts";
import { settings } from "../db/settings.ts";
import type { Caller, Deps } from "./caller.ts";
import { metaOf, writeMeta } from "./rows.ts";

type Row = typeof settings.$inferSelect;

function columns(spec: SettingsSpec) {
  return {
    restCompoundS: spec.rest_compound_s,
    restAccessoryS: spec.rest_accessory_s,
    restAutostart: spec.rest_autostart,
    rpePrompt: spec.rpe_prompt,
    defaultProgression: spec.default_progression,
    stepsLb: spec.steps_lb,
    suggestWarmups: spec.suggest_warmups,
    keepAwake: spec.keep_awake,
    appearance: spec.appearance,
    haptics: spec.haptics,
    notify: spec.notify,
    liveActivity: spec.live_activity,
    // Left out by a phone from before the setting existed: a column given undefined keeps its value.
    showLastTime: spec.show_last_time,
    sounds: spec.sounds,
    units: spec.units,
  };
}

function toSettings(row: Row): Settings {
  return {
    id: row.id,
    ...metaOf(row),
    rest_compound_s: row.restCompoundS,
    rest_accessory_s: row.restAccessoryS,
    rest_autostart: row.restAutostart,
    rpe_prompt: row.rpePrompt,
    default_progression: row.defaultProgression,
    steps_lb: row.stepsLb,
    suggest_warmups: row.suggestWarmups,
    show_last_time: row.showLastTime,
    keep_awake: row.keepAwake,
    appearance: row.appearance,
    haptics: row.haptics,
    sounds: row.sounds,
    notify: row.notify,
    live_activity: row.liveActivity,
    units: row.units,
  };
}

/** The caller's settings, or null before the phone has sent any. */
export async function getSettings(deps: Deps, caller: Caller): Promise<Settings | null> {
  const [row] = await deps.db
    .select()
    .from(settings)
    .where(and(eq(settings.athleteId, caller.athleteId), isNull(settings.deletedAt)));
  return row === undefined ? null : toSettings(row);
}

/** Creates or replaces the caller's one settings row, keeping the id it was first stored under. */
export async function saveSettings(deps: Deps, caller: Caller, spec: SettingsSpec): Promise<void> {
  const meta = writeMeta(caller, deps.now());
  const fields = columns(spec);
  await deps.db.transaction(async (tx) => {
    const updated = await tx
      .update(settings)
      .set({ ...fields, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy, rev: sql`${settings.rev} + 1` })
      .where(and(eq(settings.athleteId, caller.athleteId), isNull(settings.deletedAt)))
      .returning({ id: settings.id });
    if (updated.length === 0) {
      await tx
        .insert(settings)
        .values({ id: spec.id, ...meta, ...fields, showLastTime: spec.show_last_time ?? true })
        .onConflictDoUpdate({
          target: [settings.athleteId, settings.id],
          set: { ...fields, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy, deletedAt: null },
        });
    }
  });
}
