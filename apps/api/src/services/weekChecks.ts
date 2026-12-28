// What validate_program says about a lift's own weeks (by_week): a week twice or
// a percent with no max to take it of stops the program; a week that never runs
// or is a deload too only warns, since shortening a program can leave one.
import type { Prescription, ProgramDay, ProgramSpec } from "@topset/schema/program.ts";
import type { Finding } from "./programNormalize.ts";
import { weekSetErrors } from "./programSets.ts";

/** Errors in one lift's weeks. Each week's own sets, reps and RPE go through the prescription rules. */
export function weekErrors(item: Prescription, path: string): Finding[] {
  const seen = new Set<number>();
  return (item.by_week ?? []).flatMap((dose, at): Finding[] => {
    const found: Finding[] = [];
    if (seen.has(dose.week)) {
      found.push({
        code: "week_twice",
        path: `${path}.by_week[${at}].week`,
        message: `Week ${dose.week} is listed twice; put its sets, reps, RPE and percent in one entry.`,
      });
    }
    seen.add(dose.week);
    if (dose.pct !== undefined && item.target.kind !== "pct_e1rm") {
      found.push({
        code: "pct_without_percent",
        path: `${path}.by_week[${at}].pct`,
        message: "A week's pct needs a pct_e1rm target on the prescription.",
      });
    }
    found.push(...weekSetErrors(dose, `${path}.by_week[${at}]`));
    return found;
  });
}

export function weekWarnings(spec: Pick<ProgramSpec, "weeks" | "deload">, days: readonly ProgramDay[]): Finding[] {
  const deloads = spec.deload?.weeks ?? [];
  return days.flatMap((day, i) =>
    day.prescriptions.flatMap((item, j) => {
      const weeks = (item.by_week ?? []).map((dose) => dose.week);
      const path = `days[${i}].prescriptions[${j}].by_week`;
      const late = weeks.filter((week) => week > spec.weeks);
      const easy = weeks.filter((week) => deloads.includes(week));
      return [
        ...(late.length === 0
          ? []
          : [
              {
                code: "week_out_of_range",
                path,
                message: `Week ${late.join(", ")} is after week ${spec.weeks}, so it never runs.`,
              },
            ]),
        ...(easy.length === 0
          ? []
          : [
              {
                code: "week_and_deload",
                path,
                message: `Week ${easy.join(", ")} is written out and a deload too, so it gets lighter twice. Keep the program's own easy week and take it out of deload.`,
              },
            ]),
      ];
    }),
  );
}
