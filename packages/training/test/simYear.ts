// A year of training for one simulated lifter: weeks of workouts from the
// program, with the life events that interrupt them, and an AI that sends
// weekly updates for a while and then goes quiet.
import { calibratedLoad } from "../src/calibration/firstLoad.ts";
import type { GymInput } from "../src/types.ts";
import { addDays } from "../src/weeks.ts";
import { adapt, detrain, newBody } from "./simLifter.ts";
import type { LifeEvent, Persona } from "./simLifter.ts";
import { KG_GYM, LB_GYM, days, exercise, hotelGym } from "./simProgram.ts";
import type { Slot } from "./simProgram.ts";
import type { LiftLog, LiftMemory } from "./simSession.ts";
import { calibrationOf, workout } from "./simWorkout.ts";
import type { State } from "./simWorkout.ts";
import { childSeed, seeded } from "./simRandom.ts";

export const WEEKS = 52;
const FIRST_MONDAY = "2026-01-05";
const DAY_OFFSETS: Readonly<Record<number, readonly number[]>> = { 2: [0, 3], 3: [0, 2, 4], 4: [0, 1, 3, 4] };

export interface Year {
  readonly persona: Persona;
  readonly logs: LiftLog[];
  /** True e1RM at the end of the year, by lift. */
  readonly final: ReadonlyMap<string, number>;
}

function active(events: readonly LifeEvent[], index: number): LifeEvent | undefined {
  return events.find((e) => index >= e.week && index < e.week + e.weeks);
}

/** The AI sends updates in weeks 0–19 and 30–39 and is quiet otherwise. */
function aiTalks(index: number): boolean {
  return index < 20 || (index >= 30 && index < 40);
}

/** The load an AI proposes: only once the lift has found its weight; before that it proposes reps and RPE. */
function aiLoad(state: State, slot: Slot, at: { readonly date: string; readonly gym: GymInput }): number | null {
  const ex = exercise(slot.exercise_id);
  const calibration = calibrationOf(state, slot.exercise_id, at.date);
  if (ex?.tracking !== "weight_reps" || calibration?.state !== "calibrated") {
    return null;
  }
  const target = { reps: slot.prescription.reps?.min ?? 8, rpe: slot.prescription.rpe?.max ?? 8 };
  return calibratedLoad(calibration, target, { exercise: ex, gym: at.gym });
}

/** Whether the AI's load should replace the rules' next load: higher, or lower after a set under the range. */
function disagrees(memory: LiftMemory, slot: Slot, load: number): boolean {
  const next = memory.next?.load_lb ?? null;
  const min = slot.prescription.reps?.min ?? 0;
  const missed = (memory.history[0]?.sets ?? []).some((s) => s.type !== "warmup" && (s.reps ?? 0) < min);
  return next !== null && (load > next || (load < next && missed));
}

/**
 * The AI's weekly update, as topset://methodology asks: the app's rules set each load, and the AI moves one only
 * when what Topset knows of the lift disagrees, up for a lift the rules hold behind its strength, or down after a
 * session that missed the range. An AI that reset every load to its own estimate each week would fight the rules'
 * steps and make loads bounce.
 */
function aiUpdate(state: State, slots: readonly Slot[], at: { readonly date: string; readonly gym: GymInput }): void {
  for (const slot of slots) {
    const memory = state.memory.get(slot.exercise_id);
    const next = memory?.next;
    const load = aiLoad(state, slot, at);
    if (memory !== undefined && next !== undefined && next !== null && load !== null && disagrees(memory, slot, load)) {
      memory.next = { ...next, load_lb: load };
    }
  }
  state.aiSentOn = at.date;
}

/** Pull-ups, or assisted pull-ups for a lifter who can't yet do six. */
function program(persona: Persona): ReturnType<typeof days> {
  const canPull = (persona.strength["pull-up"] ?? 0) >= persona.bodyweight_lb * 1.2;
  return days(canPull ? "pull-up" : "assisted-pull-up");
}

function train(state: State, index: number, gym: GymInput): Set<string> {
  const { persona, random } = state;
  const monday = addDays(FIRST_MONDAY, index * 7);
  const plan = program(persona);
  if (persona.rule === "ai" && aiTalks(index)) {
    aiUpdate(state, plan.flat(), { date: monday, gym });
  }
  const worked = new Set<string>();
  for (const offset of DAY_OFFSETS[persona.days_per_week] ?? [0, 2, 4]) {
    if (random.chance(persona.skip)) {
      continue;
    }
    const slots = plan[state.session % plan.length] ?? [];
    state.session += 1;
    for (const id of workout(state, { slots, date: addDays(monday, offset), week: index, gym })) {
      worked.add(id);
    }
  }
  return worked;
}

/** One week; returns how many weeks in a row the lifter has now been away. */
function runWeek(state: State, index: number, offWeeks: number): number {
  const event = active(state.persona.events, index);
  if (event?.kind === "layoff" || event?.kind === "injury") {
    detrain(state.body, offWeeks + 1, event.kind === "injury" && index === event.week);
    return offWeeks + 1;
  }
  const gym = event?.kind === "travel" ? hotelGym(state.home) : state.home;
  const worked = train(state, index, gym);
  adapt(state.body, event?.kind === "plateau" ? 0 : state.persona.gain, worked);
  return 0;
}

export function simulateYear(persona: Persona, seed: number, index: number): Year {
  const state: State = {
    persona,
    random: seeded(childSeed(seed, 10_000 + index)),
    body: newBody(persona),
    memory: new Map(),
    logs: [],
    home: persona.unit === "kg" ? KG_GYM : LB_GYM,
    nearFailure: 0,
    session: 0,
    aiSentOn: null,
  };
  let off = 0;
  for (let i = 0; i < WEEKS; i += 1) {
    off = runWeek(state, i, off);
  }
  return { persona, logs: state.logs, final: state.body.e1rm };
}
