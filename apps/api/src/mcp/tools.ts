// The handler behind each MCP tool, bound to its contract in @topset/schema.
// Handlers stay thin: the work is in services/, shared with the app's routes.
// A contract tool with no entry here is not served yet and stays out of tools/list.
import * as plan from "@topset/schema/mcp/read-plan.ts";
import * as summary from "@topset/schema/mcp/read-summary.ts";
import * as training from "@topset/schema/mcp/read-training.ts";
import { exerciseProgress } from "../services/exercise-progress.ts";
import { searchExercises } from "../services/exercise-search.ts";
import { athleteProfile } from "../services/profile.ts";
import { programView } from "../services/program-view.ts";
import { readinessReport } from "../services/readiness.ts";
import { sessionHistory } from "../services/session-history.ts";
import { summarizeTraining } from "../services/training-summary.ts";
import { bind, type BoundTool } from "./calls.ts";
import { WRITE_TOOLS } from "./write-tools.ts";

const tools: BoundTool[] = [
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
    { name: "get_readiness", input: plan.GetReadinessInput, output: plan.GetReadinessOutput },
    async ({ deps, caller }, input) => readinessReport(deps, caller, input),
  ),
  bind(
    { name: "get_program", input: plan.GetProgramInput, output: plan.GetProgramOutput },
    async ({ deps, caller }, input) => programView(deps, caller, input),
  ),
  bind(
    { name: "search_exercises", input: plan.SearchExercisesInput, output: plan.SearchExercisesOutput },
    async ({ deps, caller }, input) => searchExercises(deps, caller, input),
  ),
];

export const BOUND_TOOLS: ReadonlyMap<string, BoundTool> = new Map(
  [...tools, ...WRITE_TOOLS].map((tool) => [tool.contract.name, tool]),
);
