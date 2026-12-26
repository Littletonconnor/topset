// The friends on the reader's running program, each in their own week of it:
// which workouts they have done, in the order done, filtered by what they
// share. Only the reader's friends show, so a friend of a friend on the same
// program stays unnamed.
import { and, eq, inArray, or } from "drizzle-orm";
import type { PartnerWorkout, ProgramPartner, ProgramTogether } from "@topset/schema/friendProgram.ts";
import { PROGRAM_PEOPLE_MAX } from "@topset/schema/friendProgram.ts";
import type { ProgramID } from "@topset/schema/ids.ts";
import { blockWeek, blockWeekStart } from "@topset/training/periods.ts";
import { addDays } from "@topset/training/weeks.ts";
import { programPeople } from "../db/programPeople.ts";
import type { Caller, Deps } from "./caller.ts";
import type { WorkoutHead } from "./friendFigures.ts";
import type { Person } from "./friendStrength.ts";
import { liftsDone } from "./friendWorkouts.ts";
import { blockOf } from "./periods.ts";
import type { ActiveProgram } from "./programs.ts";

interface OnProgram {
  readonly person: Person;
  readonly active: ActiveProgram;
}

const startOf = (head: WorkoutHead): string => head.startedAt?.toISOString() ?? `${head.localDate}T12:00:00.000Z`;

/** The first workout of each of the program's days done in the week from `from`, in the order done. */
function doneIn({ person, active }: OnProgram, from: string): PartnerWorkout[] {
  const byDay = new Map<string, WorkoutHead>();
  // Recent is newest first, so the last one written for a day is its first.
  for (const head of person.lifter.recent) {
    if (head.programId === active.program.id && head.localDate >= from && head.localDate <= addDays(from, 6)) {
      byDay.set(head.dayKey ?? "", head);
    }
  }
  return active.version.days
    .flatMap((day) => {
      const head = byDay.get(day.day_key);
      return head === undefined ? [] : [{ day, head }];
    })
    .toSorted((a, b) => startOf(a.head).localeCompare(startOf(b.head)))
    .map(({ day, head }) => ({
      session_id: head.id,
      day_key: day.day_key,
      local_date: head.localDate,
      lifts: liftsDone(person, head),
    }));
}

function partnerOf({ person, active }: OnProgram): ProgramPartner {
  const { lifter, shares } = person;
  const block = blockOf(active);
  const week = blockWeek(block, lifter.today);
  const sharesDays = shares.days && shares.workouts;
  return {
    athlete_id: lifter.id,
    display_name: lifter.athlete.display_name,
    week,
    weeks: active.version.weeks,
    starts_on: block !== null && block.start > lifter.today ? block.start : null,
    days: active.version.days.map(({ day_key, name, weekday }) => ({ day_key, name, weekday })),
    shares_days: sharesDays,
    done:
      sharesDays && block !== null && week !== null
        ? doneIn({ person, active }, blockWeekStart(block, lifter.today))
        : [],
  };
}

const runs = ({ person, active }: OnProgram) =>
  and(eq(programPeople.athleteId, person.lifter.id), eq(programPeople.programId, active.program.id));

/** The reader's running program with the friends on it, or null when they run it alone. `people` holds the reader too. */
export async function programTogether(
  deps: Deps,
  caller: Caller,
  people: readonly Person[],
): Promise<ProgramTogether | null> {
  const running = people.flatMap((person): OnProgram[] => {
    const { active } = person.lifter.plan;
    return active === null ? [] : [{ person, active }];
  });
  const mine: ProgramID | undefined = running.find(({ person }) => person.me)?.active.program.id;
  if (mine === undefined) {
    return null;
  }
  const own = deps.db
    .select({ code: programPeople.groupCode })
    .from(programPeople)
    .where(and(eq(programPeople.athleteId, caller.athleteId), eq(programPeople.programId, mine)));
  const rows = await deps.db
    .select({ athleteId: programPeople.athleteId })
    .from(programPeople)
    .where(and(inArray(programPeople.groupCode, own), or(...running.map(runs))))
    .orderBy(programPeople.createdAt, programPeople.athleteId);
  const partners = rows.flatMap((row) => {
    const found = running.find(({ person }) => !person.me && person.lifter.id === row.athleteId);
    return found === undefined ? [] : [partnerOf(found)];
  });
  return partners.length === 0 ? null : { program_id: mine, partners: partners.slice(0, PROGRAM_PEOPLE_MAX - 1) };
}
