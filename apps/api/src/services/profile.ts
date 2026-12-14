// get_athlete: who the lifter is, what their gym can load, and what this
// connection may do. The first read every AI makes.
import type { GetAthleteOutput } from "@topset/schema/mcp/readPlan.ts";
import type { z } from "zod";
import { latestBodyweight } from "./bodyweight.ts";
import { ALL_SCOPES } from "./caller.ts";
import { exerciseById } from "./catalog.ts";
import type { Caller, Deps } from "./caller.ts";
import { loadText, plural, shortDate } from "./display.ts";
import { envelope, readContext } from "./readContext.ts";
import { getSetup, setupCaveats } from "./setup.ts";

const GOAL_WORDS = { strength: "strength", muscle: "muscle", general: "general fitness" } as const;
const EXPERIENCE_WORDS = { new: "New lifter", intermediate: "Intermediate", advanced: "Advanced" } as const;

/** "182 lb (Dec 14)", dated when it came from a weigh-in. */
function bodyweightLine(bodyweight: number, weighed: { date: string } | null): string {
  return weighed === null ? loadText(bodyweight) : `${loadText(bodyweight)} (${shortDate(weighed.date)})`;
}

function connectionOf(caller: Caller) {
  const connection = caller.connection;
  if (connection === null) {
    return { name: "You", auto_accept: "off" as const, scopes: [...ALL_SCOPES] };
  }
  return { name: connection.name, auto_accept: connection.autoAccept, scopes: [...connection.scopes] };
}

export async function athleteProfile(deps: Deps, caller: Caller): Promise<z.input<typeof GetAthleteOutput>> {
  const [context, setup, weighed] = await Promise.all([
    readContext(deps, caller),
    getSetup(deps, caller),
    latestBodyweight(deps, caller),
  ]);
  const { athlete } = context;
  const bodyweight = weighed?.value ?? athlete.bodyweight_lb;
  const days = athlete.schedule.days.length;
  const headline =
    `${EXPERIENCE_WORDS[athlete.experience]}, training for ${GOAL_WORDS[athlete.goal]}, ` +
    `${plural(days, "day")} a week, ${athlete.schedule.session_minutes} min.`;
  return {
    ...envelope(context, { headline, caveats: setupCaveats(setup) }),
    athlete: {
      name: athlete.display_name,
      experience: athlete.experience,
      goal: athlete.goal,
      goal_note: athlete.goal_note,
      schedule: athlete.schedule,
      constraints: athlete.constraints,
      exercise_notes: athlete.exercise_notes.map((pinned) => ({
        exercise_id: pinned.exercise_id,
        name: exerciseById(pinned.exercise_id)?.name ?? pinned.exercise_id,
        note: pinned.note,
      })),
      bodyweight_lb: bodyweight,
      bodyweight_display: bodyweight === null ? null : bodyweightLine(bodyweight, weighed),
      units: setup.settings.units,
    },
    gym: setup.gym,
    training_settings: { progression: setup.settings.default_progression.kind, rpe_prompt: setup.settings.rpe_prompt },
    connection: connectionOf(caller),
  };
}
