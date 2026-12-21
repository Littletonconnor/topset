// The athlete's settings, their default gym, and six weeks of wearable data
// (HRV, resting heart rate, sleep, bodyweight) ending on the scenario's today,
// so readiness has a full 30-day baseline. Values follow a fixed pattern, not
// randomness, so every reset writes the same rows.
import { DataSourceID, GymID, MetricID, SettingsID } from "@topset/schema/ids.ts";
import type { AthleteID } from "@topset/schema/ids.ts";
import { dataSources, metrics } from "../../src/db/metrics.ts";
import { gyms, settings } from "../../src/db/settings.ts";
import type { Deps } from "../../src/services/caller.ts";
import { SEED_ACTOR } from "./build.ts";
import type { IdMaker } from "./build.ts";

const DAYS = 42;

type MetricRow = typeof metrics.$inferInsert;

export async function insertSettingsAndGym(deps: Deps, athlete: AthleteID, id: IdMaker): Promise<void> {
  await insertSettings(deps, athlete, id);
  await insertGym(deps, athlete, id);
}

const metaFor = (athlete: AthleteID) => ({ athleteId: athlete, createdBy: SEED_ACTOR, updatedBy: SEED_ACTOR });

async function insertSettings(deps: Deps, athlete: AthleteID, id: IdMaker): Promise<void> {
  const meta = metaFor(athlete);
  await deps.db.insert(settings).values({
    id: id("stg", SettingsID),
    ...meta,
    restCompoundS: 150,
    restAccessoryS: 90,
    restAutostart: true,
    rpePrompt: "working",
    defaultProgression: { kind: "double", miss_limit: 2, miss_action: "hold" },
    stepsLb: { barbell: 5, dumbbell: 5, machine: 5, cable: 5 },
    suggestWarmups: true,
    showLastTime: true,
    keepAwake: true,
    appearance: "system",
    haptics: "full",
    notify: {
      rest_done: true,
      ai_drafts: true,
      reminder: false,
      reminder_time: null,
      still_running: true,
      new_bests: true,
      weekly_summary: false,
      challenge_results: true,
    },
    liveActivity: true,
  });
}

async function insertGym(deps: Deps, athlete: AthleteID, id: IdMaker): Promise<void> {
  const meta = metaFor(athlete);
  await deps.db.insert(gyms).values({
    id: id("gym", GymID),
    ...meta,
    name: "Commercial gym",
    isDefault: true,
    barLb: 45,
    platesLb: [45, 35, 25, 10, 5, 2.5],
    dumbbells: { min_lb: 5, max_lb: 100, step_lb: 5 },
    machineStepLb: 5,
    equipment: [
      "barbell",
      "bench",
      "incline_bench",
      "dumbbell",
      "cable",
      "machine",
      "pullup_bar",
      "dip_bars",
      "bodyweight",
      "plate",
      "plate_loaded_machine",
      "smith_machine",
      "ez_bar",
      "rope_attachment",
      "kettlebell",
      "band",
      "squat_rack",
      "trap_bar",
      "landmine",
      "decline_bench",
      "preacher_bench",
      "box",
    ],
  });
}

/** Day n of the series, oldest first: a steady baseline with a weekly wobble, and a rough last night. */
function valuesFor(n: number, last: boolean) {
  const wobble = [0, 2, -1, 3, -2, 1, -3][n % 7] ?? 0;
  if (last) {
    return { hrv_ms: 51, resting_hr_bpm: 54, sleep_min: 405 };
  }
  return { hrv_ms: 58 + wobble, resting_hr_bpm: 52 - Math.round(wobble / 2), sleep_min: 445 + wobble * 6 };
}

const atNoonUtc = (date: string) => new Date(`${date}T12:00:00Z`);

/** Weigh-ins four mornings a week, easing from 186.4 lb, and the waist once a week. */
function bodyFor(n: number): [MetricRow["type"], number][] {
  const weighed = [0, 2, 4, 5].includes(n % 7);
  const wobble = [0.6, -0.4, 0.2, -0.6, 0.4, -0.2, 0][n % 7] ?? 0;
  const weight = Math.round((186.4 - (2.4 * n) / (DAYS - 1) + wobble) * 10) / 10;
  const waist = Math.round((34 - (0.5 * n) / (DAYS - 1)) * 10) / 10;
  const entries: [MetricRow["type"], number][] = [];
  if (weighed) {
    entries.push(["bodyweight_lb", weight]);
  }
  if (n % 7 === 0) {
    entries.push(["waist_in", waist]);
  }
  return entries;
}

export async function insertWearableData(
  deps: Deps,
  athlete: { id: AthleteID; today: string },
  id: IdMaker,
): Promise<void> {
  const source = id("src", DataSourceID);
  await deps.db.insert(dataSources).values({
    id: source,
    ...metaFor(athlete.id),
    provider: "apple_health",
    status: "connected",
    lastSyncAt: atNoonUtc(athlete.today),
  });
  const rows: MetricRow[] = [];
  for (let n = 0; n < DAYS; n += 1) {
    const date = new Date(Date.parse(`${athlete.today}T00:00:00Z`) - (DAYS - 1 - n) * 86_400_000)
      .toISOString()
      .slice(0, 10);
    const day = valuesFor(n, n === DAYS - 1);
    const entries: [MetricRow["type"], number][] = [
      ["hrv_ms", day.hrv_ms],
      ["resting_hr_bpm", day.resting_hr_bpm],
      ["sleep_min", day.sleep_min],
      ...bodyFor(n),
    ];
    for (const [type, value] of entries) {
      rows.push({
        id: id("met", MetricID),
        ...metaFor(athlete.id),
        type,
        value,
        measuredAt: atNoonUtc(date),
        localDate: date,
        sourceId: source,
        externalId: `${type}:${date}`,
      });
    }
  }
  await deps.db.insert(metrics).values(rows);
}
