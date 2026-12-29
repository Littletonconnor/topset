// Every MCP tool the server answers, by name. Each handler is bound to its
// contract in calls.ts, which checks the scope, parses the input and shapes the
// result; the work is one service call. `pnpm new:tool <name>` adds an entry here.
import type { BoundTool } from "./calls.ts";
import { READ_TOOLS } from "./readTools.ts";
import { WRITE_TOOLS } from "./writeTools.ts";
import { DEVELOPER_PEOPLE_TOOLS } from "./developerTools.ts";
import { listFeedbackTool } from "./listFeedback.ts";
import { listEarlyAccessTool } from "./listEarlyAccess.ts";
import { getBodyTool } from "./getBody.ts";
import { addExerciseTool } from "./addExercise.ts";

function byName(tools: readonly BoundTool[]): Record<string, BoundTool> {
  return Object.fromEntries(tools.map((tool) => [tool.contract.name, tool]));
}

export const TOOL_HANDLERS: Readonly<Record<string, BoundTool>> = {
  ...byName(READ_TOOLS),
  ...byName(WRITE_TOOLS),
  ...byName(DEVELOPER_PEOPLE_TOOLS),
  list_feedback: listFeedbackTool,
  list_early_access: listEarlyAccessTool,
  get_body: getBodyTool,
  add_exercise: addExerciseTool,
  // pnpm new:tool adds each tool above this line.
};
