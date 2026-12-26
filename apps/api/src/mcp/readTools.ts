// The read tools, each bound to its contract in @topset/schema. Handlers stay
// thin: the work is in services/, shared with the app's routes.
import * as body from "@topset/schema/mcp/readBody.ts";
import * as plan from "@topset/schema/mcp/readPlan.ts";
import * as search from "@topset/schema/mcp/searchExercises.ts";
import * as summary from "@topset/schema/mcp/readSummary.ts";
import * as training from "@topset/schema/mcp/readTraining.ts";
import { exerciseProgress } from "../services/exerciseProgress.ts";
import { searchExercises } from "../services/exerciseSearch.ts";
import { athleteProfile } from "../services/profile.ts";
import { programView } from "../services/programView.ts";
import { readinessReport } from "../services/readiness.ts";
import { sessionHistory } from "../services/sessionHistory.ts";
import { summarizeTraining } from "../services/trainingSummary.ts";
import { bind } from "./calls.ts";
import type { BoundTool } from "./calls.ts";

export const READ_TOOLS: readonly BoundTool[] = [
  bind({ name: "get_athlete", input: plan.GetAthleteInput, output: plan.GetAthleteOutput }, async ({ deps, caller }) =>
    athleteProfile(deps, caller),
  ),
  bind(
    {
      name: "get_training_summary",
      input: summary.GetTrainingSummaryInput,
      output: summary.GetTrainingSummaryOutput,
    },
    async ({ deps, caller }, input) => summarizeTraining(deps, caller, input),
  ),
  bind(
    { name: "get_sessions", input: training.GetSessionsInput, output: training.GetSessionsOutput },
    async ({ deps, caller }, input) => sessionHistory(deps, caller, input),
  ),
  bind(
    {
      name: "get_exercise_progress",
      input: training.GetExerciseProgressInput,
      output: training.GetExerciseProgressOutput,
    },
    async ({ deps, caller }, input) => exerciseProgress(deps, caller, input),
  ),
  bind(
    { name: "get_readiness", input: body.GetReadinessInput, output: body.GetReadinessOutput },
    async ({ deps, caller }, input) => readinessReport(deps, caller, input),
  ),
  bind(
    { name: "get_program", input: plan.GetProgramInput, output: plan.GetProgramOutput },
    async ({ deps, caller }, input) => programView(deps, caller, input),
  ),
  bind(
    { name: "search_exercises", input: search.SearchExercisesInput, output: search.SearchExercisesOutput },
    async ({ deps, caller }, input) => searchExercises(deps, caller, input),
  ),
];
