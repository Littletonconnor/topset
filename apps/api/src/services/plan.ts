// What a program planned in a span of dates.
// Planned sessions come from each day's weekday within the program's weeks;
// a day with no weekday is planned once a week. Deload weeks plan fewer sets.
import type { ProgramVersion } from "@topset/schema/program.ts";
import type { PlannedSessionInput } from "@topset/training/adherence.ts";
import { addDays, weekStart } from "@topset/training/weeks.ts";
import { blockWeek } from "@topset/training/periods.ts";
import type { BlockInput } from "@topset/training/periods.ts";

const WEEKDAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"] as const;

export interface PlannedDay {
  readonly date: string;
  readonly dayKey: string;
  readonly name: string;
  readonly week: number;
  readonly sets: number;
}

export interface PlanScope {
  readonly version: Pick<ProgramVersion, "days" | "weeks" | "deload">;
  readonly block: BlockInput;
}

function setsFor(day: ProgramVersion["days"][number], deloadDelta: number): number {
  return day.prescriptions.reduce((total, slot) => total + Math.max(1, slot.sets + deloadDelta), 0);
}

/** Each planned session from `from` to `to`, oldest first. Undated days fall on their week's Monday. */
export function plannedDays(scope: PlanScope, span: { from: string; to: string }): PlannedDay[] {
  const { version, block } = scope;
  const planned: PlannedDay[] = [];
  for (let date = span.from; date <= span.to; date = addDays(date, 1)) {
    const week = blockWeek(block, date);
    if (week === null) {
      continue;
    }
    const weekday = WEEKDAYS[(new Date(`${date}T00:00:00Z`).getUTCDay() + 6) % 7];
    const deloadDelta = version.deload?.weeks.includes(week) === true ? version.deload.sets_delta : 0;
    for (const day of version.days) {
      const dated = day.weekday === weekday || (day.weekday === null && date === weekStart(date));
      if (dated) {
        planned.push({ date, dayKey: day.day_key, name: day.name, week, sets: setsFor(day, deloadDelta) });
      }
    }
  }
  return planned;
}

/** The plan in the shape packages/training's adherence reads. */
export function plannedInputs(days: readonly PlannedDay[]): PlannedSessionInput[] {
  return days.map((day) => ({ local_date: day.date, day_key: day.dayKey, name: day.name, sets_planned: day.sets }));
}
