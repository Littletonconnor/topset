// The challenges that start themselves: turning one on or off, where everyone
// stands, and the months the caller won. A month is stored the first time it is
// read after it ends, so its trophy never changes. MCP never calls this file.
import { and, desc, eq } from "drizzle-orm";
import { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import type { AutomaticChallenge, AutomaticChallenges, AutomaticWin } from "@topset/schema/automaticChallenges.ts";
import { addDays } from "@topset/training/weeks.ts";
import { automaticChallenges, automaticMonths } from "../db/automaticChallenges.ts";
import { isMonthly, monthsBetween, periodBefore, periodOn, startsOn } from "./automaticPeriods.ts";
import { hasResult, monthResult, standingsIn } from "./automaticStandings.ts";
import type { View } from "./automaticStandings.ts";
import { BACK_DAYS, countsIn, isOn, loadAutomaticWorld, zonesOf } from "./automaticWorld.ts";
import type { SwitchRow } from "./automaticWorld.ts";
import type { Caller, Deps } from "./caller.ts";
import { localDate } from "./periods.ts";
import { writeMeta } from "./rows.ts";

type MonthRow = typeof automaticMonths.$inferSelect;

/** Whether the row already says what the tap asks for. */
const isSet = (row: SwitchRow, on: boolean): boolean => (on ? isOn(row) : row.offOn !== null);

/** The switch as it is after a tap. Back on in the same week or month, nothing is lost. */
function switched(
  row: SwitchRow | null,
  tap: { kind: AutomaticKind; on: boolean; today: string },
): Pick<SwitchRow, "startsOn" | "offOn"> {
  const { kind, on, today } = tap;
  const before = row?.startsOn ?? null;
  if (!on) {
    return { startsOn: before, offOn: today };
  }
  const keeps = before !== null && (row?.offOn ?? today) >= periodOn(kind, today).from;
  return { startsOn: keeps ? before : startsOn(kind, today), offOn: null };
}

export async function setAutomatic(
  deps: Deps,
  caller: Caller,
  input: { kind: AutomaticKind; on: boolean },
): Promise<void> {
  const [[row], zones] = await Promise.all([
    deps.db
      .select()
      .from(automaticChallenges)
      .where(and(eq(automaticChallenges.athleteId, caller.athleteId), eq(automaticChallenges.kind, input.kind))),
    zonesOf(deps, caller, []),
  ]);
  if (row !== undefined && isSet(row, input.on)) {
    return;
  }
  const today = localDate(deps.now(), zones.get(caller.athleteId) ?? "UTC");
  const next = switched(row ?? null, { ...input, today });
  const meta = writeMeta(caller, deps.now());
  await deps.db
    .insert(automaticChallenges)
    .values({ ...meta, kind: input.kind, ...next })
    .onConflictDoUpdate({
      target: [automaticChallenges.athleteId, automaticChallenges.kind],
      set: { ...next, updatedAt: meta.updatedAt, updatedBy: meta.updatedBy },
    });
}

function challengeOf(view: View, kind: AutomaticKind): AutomaticChallenge {
  const { world, me } = view;
  const rows = world.switches.filter((row) => row.kind === kind);
  const mine = rows.find((row) => row.athleteId === me);
  const on = mine !== undefined && isOn(mine);
  const now = periodOn(kind, world.today);
  const last = periodBefore(kind, now);
  return {
    kind,
    every: isMonthly(kind) ? "month" : "week",
    on,
    answered: mine !== undefined,
    starts_on: on ? mine.startsOn : null,
    friends: rows.filter((row) => row.athleteId !== me && isOn(row)).map((row) => row.athleteId),
    now: on && countsIn(mine, now) ? standingsIn(view, kind, now) : null,
    last: on && hasResult(view, kind, last) ? standingsIn(view, kind, last) : null,
  };
}

/** Stores every month of the caller's that has ended since the last read, won or not. */
async function settleMonths(deps: Deps, caller: Caller, view: View): Promise<void> {
  const { world } = view;
  const mine = world.switches.filter((row) => row.athleteId === caller.athleteId);
  const stored = await deps.db
    .select({ kind: automaticMonths.kind, month: automaticMonths.month })
    .from(automaticMonths)
    .where(eq(automaticMonths.athleteId, caller.athleteId));
  const have = new Set(stored.map((row) => `${row.kind}:${row.month}`));
  // A month whose first weeks are no longer read would be settled on part of it.
  const oldest = addDays(world.today, -(BACK_DAYS - 31));
  const fresh = mine.flatMap(({ kind, startsOn: began, offOn }) =>
    began === null
      ? []
      : monthsBetween(began > oldest ? began : oldest, offOn ?? world.today)
          .filter((month) => !have.has(`${kind}:${month}`))
          .flatMap((month) => {
            const result = monthResult(view, kind, month);
            return result === null ? [] : [{ ...writeMeta(caller, deps.now()), kind, month, ...result }];
          }),
  );
  if (fresh.length > 0) {
    await deps.db.insert(automaticMonths).values(fresh).onConflictDoNothing();
  }
}

const wonBy = (deps: Deps, caller: Caller): Promise<MonthRow[]> =>
  deps.db
    .select()
    .from(automaticMonths)
    .where(and(eq(automaticMonths.athleteId, caller.athleteId), eq(automaticMonths.won, true)))
    .orderBy(desc(automaticMonths.month), automaticMonths.kind);

const winOf = (row: MonthRow): AutomaticWin => ({
  kind: row.kind,
  month: row.month,
  weeks_won: row.weeksWon,
  weeks: row.weeks,
  score: row.score,
});

/** All five with everyone in them, and the months the caller won. */
export async function getAutomatic(deps: Deps, caller: Caller): Promise<AutomaticChallenges> {
  const world = await loadAutomaticWorld(deps, caller);
  const view = { world, me: caller.athleteId, now: deps.now() };
  await settleMonths(deps, caller, view);
  const wins = await wonBy(deps, caller);
  return {
    challenges: AutomaticKind.options.map((kind) => challengeOf(view, kind)),
    wins: wins.map(winOf),
  };
}
