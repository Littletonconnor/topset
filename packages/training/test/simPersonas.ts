// A cast of simulated lifters: beginners and veterans, stalls, injuries,
// travel, missed weeks, pounds and kilograms, with and without an AI.
import type { Experience } from "../src/calibration/priors.ts";
import type { Kind, LifeEvent, Persona } from "./simLifter.ts";
import { childSeed, seeded } from "./simRandom.ts";
import type { Random } from "./simRandom.ts";

const KINDS: readonly Kind[] = [
  "beginner",
  "intermediate",
  "advanced",
  "staller",
  "injured",
  "traveller",
  "irregular",
  "older",
  "ai",
];

/** Male e1RM in pounds for each experience level; dumbbells per hand. Pull-ups are a multiple of bodyweight. */
export const STRENGTH: Readonly<Record<string, Readonly<Record<Experience, number>>>> = {
  "back-squat": { new: 135, intermediate: 255, advanced: 385 },
  "barbell-bench-press": { new: 115, intermediate: 205, advanced: 290 },
  "barbell-row": { new: 95, intermediate: 175, advanced: 245 },
  "dumbbell-lateral-raise": { new: 14, intermediate: 26, advanced: 36 },
  deadlift: { new: 175, intermediate: 325, advanced: 455 },
  "overhead-press": { new: 75, intermediate: 130, advanced: 180 },
  "pull-up": { new: 0.9, intermediate: 1.25, advanced: 1.55 },
  "leg-press": { new: 250, intermediate: 450, advanced: 650 },
  "lat-pulldown": { new: 100, intermediate: 170, advanced: 230 },
  "dumbbell-curl": { new: 22, intermediate: 38, advanced: 52 },
};

export const GROWTH: Readonly<Record<Experience, { gain: number; ceiling: number }>> = {
  new: { gain: 0.03, ceiling: 1.6 },
  intermediate: { gain: 0.012, ceiling: 1.2 },
  advanced: { gain: 0.005, ceiling: 1.07 },
};

function experienceOf(kind: Kind, random: Random): Experience {
  if (kind === "beginner") {
    return "new";
  }
  if (kind === "advanced") {
    return "advanced";
  }
  return random.pick(["new", "intermediate", "intermediate", "advanced"] as const);
}

interface Build {
  readonly experience: Experience;
  readonly sex: Persona["sex"];
  readonly bodyweight: number;
}

/** Women and unset: about 60% of the male numbers on upper-body lifts, 72% on lower. */
function sexScale(id: string, sex: Persona["sex"]): number {
  if (sex === "male") {
    return 1;
  }
  return ["back-squat", "deadlift", "leg-press"].includes(id) ? 0.72 : 0.6;
}

function strengthFor({ experience, sex, bodyweight }: Build, random: Random) {
  const out: Record<string, number> = {};
  for (const [id, row] of Object.entries(STRENGTH)) {
    const base = id === "pull-up" ? row[experience] * bodyweight : row[experience] * sexScale(id, sex);
    out[id] = base * random.between(0.8, 1.2);
  }
  out["assisted-pull-up"] = out["pull-up"] ?? bodyweight;
  return out;
}

function eventsFor(kind: Kind, random: Random): LifeEvent[] {
  const events: LifeEvent[] = [];
  if (kind === "staller") {
    events.push({ week: random.int(8, 14), kind: "plateau", weeks: random.int(10, 20) });
  }
  if (kind === "injured") {
    events.push({ week: random.int(12, 36), kind: "injury", weeks: random.int(3, 8) });
  }
  if (kind === "traveller") {
    for (const week of [random.int(4, 14), random.int(18, 30), random.int(34, 46)]) {
      events.push({ week, kind: "travel", weeks: random.int(1, 2) });
    }
  }
  if (kind === "irregular" || random.chance(0.25)) {
    events.push({ week: random.int(10, 44), kind: "layoff", weeks: random.int(2, 9) });
  }
  return events;
}

/** Older lifters gain half as much, half as fast. */
function growthFor(growth: { gain: number; ceiling: number }, older: boolean) {
  const share = older ? 0.5 : 1;
  return { ceiling: 1 + (growth.ceiling - 1) * share, gain: growth.gain * share };
}

/** New lifters rate effort less well: a wider spread, and a lean toward calling sets harder. */
function ratingFor(experience: Experience, random: Random) {
  return experience === "new"
    ? { rpe_bias: random.between(-0.5, 1.5), rpe_noise: 1 }
    : { rpe_bias: random.between(-1, 1), rpe_noise: 0.6 };
}

function ruleFor(kind: Kind, index: number): Persona["rule"] {
  if (kind === "ai") {
    return "ai";
  }
  return index % 11 === 10 ? "fixed" : "double";
}

function persona(index: number, seed: number): Persona {
  const random = seeded(childSeed(seed, index));
  const kind = KINDS[index % KINDS.length] ?? "intermediate";
  const sex = (["male", "female", null] as const)[index % 3] ?? null;
  const experience = experienceOf(kind, random);
  const bodyweight = (sex === "female" ? 140 : 180) * random.between(0.8, 1.3);
  const growth = GROWTH[experience];
  const older = kind === "older";
  return {
    id: `${String(index).padStart(3, "0")}-${kind}`,
    kind,
    unit: index % 3 === 1 ? "kg" : "lb",
    sex,
    age: older ? random.int(65, 78) : random.int(18, 55),
    experience,
    bodyweight_lb: bodyweight,
    days_per_week: random.pick([2, 3, 3, 4]),
    strength: strengthFor({ experience, sex, bodyweight }, random),
    ...growthFor(growth, older),
    ...ratingFor(experience, random),
    rates: random.pick([0, 0.5, 0.9, 1, 1]),
    style: random.pick(["by_rpe", "to_top"] as const),
    rule: ruleFor(kind, index),
    skip: kind === "irregular" ? 0.3 : random.between(0, 0.12),
    events: eventsFor(kind, random),
  };
}

/** `count` lifters from `seed`. Lifter n is the same whatever the count. */
export function personas(count: number, seed: number): Persona[] {
  return Array.from({ length: count }, (_, i) => persona(i, seed));
}
