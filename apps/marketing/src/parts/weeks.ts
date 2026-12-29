// Four made-up weeks of one lift, to show how a program moves on. The weights come from the same rules as the app's.
import { nextTarget } from "@topset/training/progression/nextTarget.ts";
import { percentWeek } from "@topset/training/percentWave.ts";
import { exerciseOf } from "./catalog.ts";
import type { ProgramLift } from "./catalog.ts";
import type { ProgramPage } from "./programPages.ts";

/** Lifts most people know, with a weight whose next step is a small one. */
const EXAMPLES: Readonly<Record<string, { readonly name: string; readonly pounds: number }>> = {
  "back-squat": { name: "squat", pounds: 185 },
  "barbell-bench-press": { name: "bench press", pounds: 135 },
  "barbell-hip-thrust": { name: "hip thrust", pounds: 185 },
  "cable-curl": { name: "cable curl", pounds: 50 },
  "dumbbell-bench-press": { name: "dumbbell bench press", pounds: 50 },
  "lat-pulldown": { name: "lat pulldown", pounds: 120 },
  "leg-press": { name: "leg press", pounds: 180 },
  "overhead-press": { name: "overhead press", pounds: 95 },
  "trap-bar-deadlift": { name: "trap bar deadlift", pounds: 225 },
};

/** One week on its peg. */
export interface PegWeek {
  /** The big number: "180 lb", "75%" or "8 reps". */
  readonly top: string;
  /** What was done with it: "10, 9, 8". */
  readonly under: string;
  readonly plates: number;
  /** Whether its last plate is gold, for the step up. */
  readonly gold: boolean;
}

export interface Example {
  readonly lift: ProgramLift;
  /** The lift inside a sentence. */
  readonly name: string;
  readonly weeks: readonly PegWeek[];
}

/** Reps for each set: `first`, then one fewer a set, never under the bottom of the range. */
const falling = (sets: number, first: number, least: number): number[] =>
  Array.from({ length: sets }, (_, set) => Math.max(least, first - set));

/** The weight after every set reaches the top of its range, as the app works it out. */
function stepUp({ exercise, sets, reps }: ProgramLift, pounds: number): number {
  const { loading_type, tracking } = exerciseOf(exercise);
  const target = nextTarget({
    rule: { kind: "double" },
    prescription: { sets, reps, rpe: null, target: { kind: "rpe" } },
    exercise: { loading_type, tracking },
    history: [
      {
        local_date: "2026-01-05",
        sets: falling(sets, reps.max, reps.max).map((done) => ({
          type: "working",
          load_lb: pounds,
          reps: done,
          rpe: null,
        })),
      },
    ],
  });
  return target.load_lb ?? pounds;
}

const atWeight = (load: number, done: readonly number[], up = false): PegWeek => ({
  top: `${load} lb`,
  under: done.join(", "),
  plates: up ? 5 : 4,
  gold: up,
});

function byWeight(lift: ProgramLift, pounds: number): PegWeek[] {
  const { sets, reps } = lift;
  const { min, max } = reps;
  const span = max - min;
  const nearly = min + Math.ceil(span * 0.75);
  return [
    atWeight(pounds, falling(sets, min + Math.round(span / 2), min)),
    atWeight(pounds, [nearly, ...falling(sets - 1, nearly - 1, nearly - 1)]),
    atWeight(pounds, falling(sets, max, max)),
    atWeight(stepUp(lift, pounds), [min + 1, ...falling(sets - 1, min, min)], true),
  ];
}

function byPercent({ sets, reps, percent = 0 }: ProgramLift): PegWeek[] {
  const slot = { pct: percent, reps, amrap_last: false };
  return [1, 2, 3, 4].map((week) => {
    const done = percentWeek(slot, { week, weeks: 4, deloads: [4] });
    return {
      top: `${done.pct}%`,
      under: `${sets} × ${done.reps?.max ?? 0}`,
      plates: week === 4 ? 2 : week + 2,
      gold: week === 3,
    };
  });
}

function byReps({ sets, reps }: ProgramLift): PegWeek[] {
  const step = (reps.max - reps.min) / 3;
  return [0, 1, 2, 3].map((week) => ({
    top: `${Math.round(reps.min + step * week)} reps`,
    under: `${sets} sets`,
    plates: week + 2,
    gold: week === 3,
  }));
}

/** Whether a lift can show the weeks: the one asked for, else the first with a weight here. */
const shows = (exercise: string, asked: string | undefined): boolean =>
  asked === undefined ? exercise in EXAMPLES : exercise === asked;

/** The lift a program's page follows for four weeks. */
export function exampleFor({ program, version, example, harder }: ProgramPage): Example {
  const lifts = version.days.flatMap((day) => day.lifts);
  // With no small steps in weight, the first lift shows its reps.
  const lift = harder === undefined ? lifts.find(({ exercise }) => shows(exercise, example)) : lifts[0];
  if (lift === undefined) {
    throw new Error(`${program.name} has no lift to show its weeks with.`);
  }
  const { name = exerciseOf(lift.exercise).name.toLowerCase(), pounds = 0 } = EXAMPLES[lift.exercise] ?? {};
  if (harder !== undefined) {
    return { lift, name, weeks: byReps(lift) };
  }
  return { lift, name, weeks: lift.percent === undefined ? byWeight(lift, pounds) : byPercent(lift) };
}
