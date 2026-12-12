// Home's four MCP tools, bound to their contracts (RFC 0016, part 5). Each is
// one service call; the checks live in services/.
import * as home from "@topset/schema/mcp/writeHome.ts";
import { getHomeContext } from "../services/homeContext.ts";
import { publishInsight } from "../services/publishInsight.ts";
import { resolveInsight, updateInsight } from "../services/updateInsight.ts";
import { bind } from "./calls.ts";
import type { BoundTool } from "./calls.ts";

export const HOME_TOOLS: readonly BoundTool[] = [
  bind(
    { name: "get_home_context", input: home.GetHomeContextInput, output: home.GetHomeContextOutput },
    async ({ deps, caller }) => getHomeContext(deps, caller),
  ),
  bind(
    { name: "publish_insight", input: home.PublishInsightInput, output: home.InsightWriteOutput },
    async ({ deps, caller }, input) => publishInsight(deps, caller, input),
  ),
  bind(
    { name: "update_insight", input: home.UpdateInsightInput, output: home.InsightWriteOutput },
    async ({ deps, caller }, input) => updateInsight(deps, caller, input),
  ),
  bind(
    { name: "resolve_insight", input: home.ResolveInsightInput, output: home.ResolveInsightOutput },
    async ({ deps, caller }, input) => resolveInsight(deps, caller, input),
  ),
];
