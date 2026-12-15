// Runs the simulated lifters through their year and gathers what the checks
// found, with a short report a person can read in a CI job summary.
import { useDisplayUnit } from "../src/units.ts";
import { groupBy, perLog } from "./simChecks.ts";
import type { Finding } from "./simChecks.ts";
import { personas } from "./simPersonas.ts";
import { perLift } from "./simTrends.ts";
import { WEEKS, simulateYear } from "./simYear.ts";
import type { Year } from "./simYear.ts";

export interface Simulation {
  readonly seed: number;
  readonly years: readonly Year[];
  readonly findings: readonly Finding[];
}

export function simulate(count: number, seed: number): Simulation {
  const years: Year[] = [];
  const findings: Finding[] = [];
  // Put back whatever source the caller had, such as the API's per-request unit.
  const before = useDisplayUnit(() => "lb");
  try {
    for (const [index, persona] of personas(count, seed).entries()) {
      useDisplayUnit(() => persona.unit);
      const year = simulateYear(persona, seed, index);
      years.push(year);
      findings.push(...perLog(year), ...perLift(year));
    }
  } finally {
    useDisplayUnit(before);
  }
  return { seed, years, findings };
}

/** Counts by check, then the first few findings of each. */
export function report(simulation: Simulation, perCheck = 5): string {
  const { seed, years, findings } = simulation;
  const workouts = years.reduce((n, y) => n + new Set(y.logs.map((l) => l.date)).size, 0);
  const lines = [
    `# Simulated lifters`,
    "",
    `${years.length} lifters, ${WEEKS} weeks, ${workouts} workouts, seed ${seed}.`,
    "",
    findings.length === 0 ? "No findings." : `${findings.length} findings:`,
  ];
  for (const [check, group] of groupBy(findings, (f) => f.check)) {
    const lifters = new Set(group.map((f) => f.lifter)).size;
    lines.push("", `## ${check}: ${group.length} (${lifters} lifters)`, "");
    for (const f of group.slice(0, perCheck)) {
      lines.push(`- ${f.lifter} · ${f.lift} · ${f.date}: ${f.detail}`);
    }
  }
  return `${lines.join("\n")}\n`;
}
