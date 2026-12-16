// Where the lifter stands in a program: the week, the next session, what today
// is, and what a break does.
import { blockWeek } from "@topset/training/periods.ts";
import type { LoggedSession } from "./history.ts";
import { nextUndone } from "./plan.ts";
import type { PlanScope } from "./plan.ts";
import type { ReadContext } from "./readContext.ts";

/** The next planned session not yet done, within two weeks. */
function nextSession(scope: PlanScope, sessions: readonly LoggedSession[], today: string) {
  const next = nextUndone(scope, sessions, today);
  return next === null ? null : { date: next.date, day_key: next.dayKey, name: next.name, week: next.week };
}

/** What a break does, the same for every program. Keep it in step with topset://methodology. */
export const AWAY =
  "A break doesn't pause the program: its weeks keep counting from the start date, missed days stay missed, and each slot's target holds. Back within 4 weeks, loads pick up where they were; after longer, the first loads come back lighter, 1% a week away. To restart where it stopped, propose the program again from today.";

/** Today: done when a workout was logged today, planned when today's program day is still to do, else rest. */
export function todayOf(
  next: { date: string; day_key: string; name: string } | null,
  sessions: readonly LoggedSession[],
  today: string,
) {
  const logged = sessions.find((session) => session.local_date === today);
  if (logged !== undefined) {
    return { date: today, status: "done" as const, day_key: logged.day_key, display: "Today's workout is logged." };
  }
  if (next?.date === today) {
    return {
      date: today,
      status: "planned" as const,
      day_key: next.day_key,
      display: `${next.name} is today and not logged yet. A workout in progress shows once it's finished.`,
    };
  }
  return { date: today, status: "rest" as const, day_key: null, display: "Today is a rest day in the program." };
}

export function positionOf(scope: PlanScope | null, sessions: readonly LoggedSession[], context: ReadContext) {
  if (scope === null) {
    return { week: null, nextWeek: null, position: null };
  }
  const week = blockWeek(scope.block, context.today);
  const next = nextSession(scope, sessions, context.today);
  const nextSessionLine = next === null ? null : { date: next.date, day_key: next.day_key, name: next.name };
  return {
    week,
    nextWeek: next?.week ?? null,
    position:
      week === null
        ? null
        : {
            week,
            of: scope.version.weeks,
            next_session: nextSessionLine,
            today: todayOf(nextSessionLine, sessions, context.today),
            away: AWAY,
          },
  };
}
