// Lifters picked to sit at the edges of the progression math: the lightest
// and heaviest loads, ratings far off the truth or missing, long breaks,
// injuries, hotel gyms, assisted pull-ups and each progression rule. They
// train a year with every call into the math recorded, and the Swift port
// replays those calls (writeSimLifters.ts writes them for it).
import type { Persona } from "./simLifter.ts";
import { EDGES } from "./simEdgeCast.ts";
import type { Edge } from "./simEdgeCast.ts";
import { GROWTH, STRENGTH } from "./simPersonas.ts";

function strength(edge: Edge): Record<string, number> {
  const out: Record<string, number> = {};
  for (const [id, row] of Object.entries(STRENGTH)) {
    out[id] =
      id === "pull-up" ? (edge.pull ?? row[edge.experience]) * edge.bodyweight_lb : row[edge.experience] * edge.strong;
  }
  out["assisted-pull-up"] = out["pull-up"] ?? edge.bodyweight_lb;
  return out;
}

function persona(edge: Edge): Persona {
  return {
    id: edge.id,
    kind: edge.kind,
    unit: "lb",
    sex: edge.sex,
    age: 32,
    experience: edge.experience,
    bodyweight_lb: edge.bodyweight_lb,
    days_per_week: 3,
    strength: strength(edge),
    ...GROWTH[edge.experience],
    rpe_bias: 0,
    rpe_noise: edge.experience === "new" ? 1 : 0.6,
    rates: 1,
    style: "by_rpe",
    rule: "double",
    skip: 0.05,
    events: [],
    ...edge.changes,
  };
}

export function edgeLifters(): { readonly persona: Persona; readonly about: string }[] {
  return EDGES.map((edge) => ({ persona: persona(edge), about: edge.about }));
}
