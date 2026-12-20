// The edge-case lifters, one line each: who they are and what about them
// sits at an edge of the progression math. simEdgeLifters.ts makes each a
// simulated persona.
import type { Experience } from "../src/calibration/priors.ts";
import type { Kind, LifeEvent, Persona } from "./simLifter.ts";

export interface Edge {
  readonly id: string;
  /** What makes this lifter an edge case, in a few words. */
  readonly about: string;
  readonly kind: Kind;
  readonly experience: Experience;
  readonly sex: Persona["sex"];
  readonly bodyweight_lb: number;
  /** Day-one strength as a share of the table's numbers for their experience. */
  readonly strong: number;
  /** Day-one pull-up strength as a multiple of bodyweight, when not the table's. */
  readonly pull?: number;
  readonly changes?: Partial<Persona>;
}

const layoff = (week: number, weeks: number): LifeEvent => ({ week, kind: "layoff", weeks });
const injury = (week: number, weeks: number): LifeEvent => ({ week, kind: "injury", weeks });
const travel = (week: number): LifeEvent => ({ week, kind: "travel", weeks: 2 });

export const EDGES: readonly Edge[] = [
  {
    id: "tiny-kg-beginner",
    about: "new, light, kilograms: the smallest plates and dumbbells",
    kind: "beginner",
    experience: "new",
    sex: "female",
    bodyweight_lb: 105,
    strong: 0.45,
    changes: { unit: "kg" },
  },
  {
    id: "heavy-advanced",
    about: "advanced and very strong: dumbbells past the rack, big plates",
    kind: "advanced",
    experience: "advanced",
    sex: "male",
    bodyweight_lb: 265,
    strong: 1.3,
    changes: { days_per_week: 4 },
  },
  {
    id: "over-rater",
    about: "calls every set two points harder than it was",
    kind: "intermediate",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 185,
    strong: 1,
    changes: { rpe_bias: 2 },
  },
  {
    id: "sandbagger",
    about: "calls hard sets easy, mostly RPE 6",
    kind: "intermediate",
    experience: "intermediate",
    sex: null,
    bodyweight_lb: 170,
    strong: 1,
    changes: { rpe_bias: -2.5 },
  },
  {
    id: "never-rates",
    about: "never logs an RPE",
    kind: "intermediate",
    experience: "intermediate",
    sex: "female",
    bodyweight_lb: 150,
    strong: 0.65,
    changes: { rates: 0 },
  },
  {
    id: "to-top-grinder",
    about: "takes every set to the top of the range, to failure",
    kind: "intermediate",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 200,
    strong: 1,
    changes: { style: "to_top" },
  },
  {
    id: "older-layoff-kg",
    about: "74, kilograms, nine weeks off mid-year",
    kind: "older",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 175,
    strong: 0.7,
    changes: { unit: "kg", age: 74, events: [layoff(10, 9)] },
  },
  {
    id: "injured-twice",
    about: "two injuries, back each time 15% weaker",
    kind: "injured",
    experience: "intermediate",
    sex: "female",
    bodyweight_lb: 140,
    strong: 0.65,
    changes: { events: [injury(8, 4), injury(30, 6)] },
  },
  {
    id: "always-travelling",
    about: "two weeks in a hotel gym every two months",
    kind: "traveller",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 180,
    strong: 1,
    changes: { events: [4, 12, 20, 28, 36, 44].map(travel) },
  },
  {
    id: "assisted-pull",
    about: "heavy beginner on assisted pull-ups",
    kind: "beginner",
    experience: "new",
    sex: "male",
    bodyweight_lb: 235,
    strong: 0.9,
    pull: 0.55,
  },
  {
    id: "fixed-rule",
    about: "fixed loads: Topset never moves them",
    kind: "intermediate",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 190,
    strong: 1,
    changes: { rule: "fixed" },
  },
  {
    id: "ai-coached-kg",
    about: "an AI sets loads part of the year, kilograms",
    kind: "ai",
    experience: "intermediate",
    sex: "female",
    bodyweight_lb: 135,
    strong: 0.65,
    changes: { rule: "ai", unit: "kg" },
  },
  {
    id: "two-days-irregular",
    about: "two days a week, skips a third of them, a month off",
    kind: "irregular",
    experience: "new",
    sex: null,
    bodyweight_lb: 160,
    strong: 0.8,
    changes: { days_per_week: 2, skip: 0.35, events: [layoff(22, 5)] },
  },
  {
    id: "long-plateau",
    about: "stops getting stronger for 30 weeks",
    kind: "staller",
    experience: "intermediate",
    sex: "male",
    bodyweight_lb: 195,
    strong: 1,
    changes: { events: [{ week: 4, kind: "plateau", weeks: 30 }] },
  },
];
