// MCP tool add_exercise, bound to its contract. calls.ts checks the scope and parses
// the input; the handler is one service call.
import { AddExerciseInput, AddExerciseOutput } from "@topset/schema/mcp/writeProgram.ts";
import { addExercise } from "../services/addExercise.ts";
import { bind } from "./calls.ts";

export const addExerciseTool = bind(
  { name: "add_exercise", input: AddExerciseInput, output: AddExerciseOutput },
  async ({ deps, caller }, input) => addExercise(deps, caller, input),
);
