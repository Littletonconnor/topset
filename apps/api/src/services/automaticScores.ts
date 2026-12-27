// One lifter's score in one week or month of a challenge that starts itself,
// read from training already logged.
import type { AutomaticKind } from "@topset/schema/automaticChallenges.ts";
import { planPoints } from "@topset/training/challengeScore.ts";
import { fastestMile } from "@topset/training/fastestMile.ts";
import { metresIn } from "@topset/training/milesScore.ts";
import type { RunInput } from "@topset/training/runRecords.ts";
import type { Span } from "./automaticPeriods.ts";
import { setsPlanFor } from "./friendChallengePlans.ts";
import { cardioMinutes } from "./friendChallengeScores.ts";
import type { Lifter } from "./friendFigures.ts";
import { newBestsIn } from "./friendMonth.ts";
import { programmedSetsIn } from "./friendPlan.ts";
import type { ActiveProgram } from "./programs.ts";

/** A lifter with what their account alone doesn't hold: their runs' splits and the programs they ran. */
export interface Entry {
  readonly lifter: Lifter;
  readonly runs: readonly RunInput[];
  /** The latest started first. */
  readonly ran: readonly ActiveProgram[];
}

export interface Score {
  readonly trained: boolean;
  /** What is shown; null with nothing yet. */
  readonly score: number | null;
  readonly planned: number | null;
  /** What it is ranked by: the more the better, 0 with nothing yet. */
  readonly rank: number;
}

const inSpan = (day: string, span: Span) => day >= span.from && day <= span.to;

/** The week's sets in the program that ran then, or with none the days they usually train at their usual sets. */
function plannedSets({ lifter, ran }: Entry, week: Span): number {
  for (const active of ran.filter(({ program }) => (program.ended_on ?? week.to) >= week.from)) {
    const sets = programmedSetsIn({ active, usualDays: 0 }, week);
    if (sets !== null) {
      return sets;
    }
  }
  return setsPlanFor({ ...lifter, plan: { ...lifter.plan, active: null } }, week);
}

/** Sets past the plan never count, so nobody wins a week by overdoing it. */
function planScore(entry: Entry, week: Span): Omit<Score, "trained"> {
  const planned = plannedSets(entry, week);
  const done = [...entry.lifter.liftSets].reduce((sum, [day, sets]) => sum + (inSpan(day, week) ? sets : 0), 0);
  const score = Math.min(Math.round(done), planned);
  return { score, planned, rank: planPoints(score, planned) };
}

function figure(entry: Entry, kind: Exclude<AutomaticKind, "plan">, span: Span): number | null {
  switch (kind) {
    case "miles": {
      return Math.round(metresIn(entry.lifter.moved, span));
    }
    case "minutes": {
      return cardioMinutes(entry.lifter, span);
    }
    case "fastest_mile": {
      return fastestMile(entry.runs.filter((run) => inSpan(run.local_date, span)));
    }
    case "new_bests": {
      return newBestsIn(entry.lifter, span);
    }
  }
}

export function scoreIn(entry: Entry, kind: AutomaticKind, span: Span): Score {
  const trained = entry.lifter.days.some((day) => inSpan(day, span));
  if (!trained) {
    return { trained, score: null, planned: null, rank: 0 };
  }
  if (kind === "plan") {
    return { trained, ...planScore(entry, span) };
  }
  const score = figure(entry, kind, span);
  const rank = kind === "fastest_mile" && score !== null ? 1 / score : (score ?? 0);
  return { trained, score, planned: null, rank };
}
