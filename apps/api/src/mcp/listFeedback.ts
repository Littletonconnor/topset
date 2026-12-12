// MCP tool list_feedback, bound to its contract. calls.ts checks the scope and parses
// the input; the handler is one service call.
import { ListFeedbackInput, ListFeedbackOutput } from "@topset/schema/mcp/readFeedback.ts";
import { listFeedback } from "../services/feedback.ts";
import { bind } from "./calls.ts";

export const listFeedbackTool = bind(
  { name: "list_feedback", input: ListFeedbackInput, output: ListFeedbackOutput },
  async ({ deps, caller }, input) => listFeedback(deps, caller, input),
);
