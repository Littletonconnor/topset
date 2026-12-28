// Home's four tools, spread into TOOLS in tools.ts.
import * as home from "./writeHome.ts";
import { read, write, replacingWrite } from "./toolContract.ts";
import type { ToolContract } from "./toolContract.ts";

export const HOME_TOOLS: readonly ToolContract[] = [
  read({
    name: "get_home_context",
    title: "Home",
    scope: "training:read",
    description:
      "What Home holds before a post: what is due (a look back each week and when a program ends; empty means end the run), the lifter's stage, the widgets they keep, active insights from every AI, what they did to yours since you last asked, dismissed topics you must not post about, goals and limits left.",
    input: home.GetHomeContextInput,
    output: home.GetHomeContextOutput,
  }),
  write({
    name: "publish_insight",
    title: "Post to Home",
    scope: "home:write",
    description:
      "Adds one finding to Your progress on the lifter's Home, as one row. Pick a template (recommendation and experiment show as Next step, attention as Heads up, milestone as Win, trend, comparison, observation and check_in as Your numbers, question as Ask), a topic, one headline of 60 characters or less, and figures Topset resolves. Every number in your words must be in the figures, or it fails with unsupported_number. Only post what is the lifter's own, new, actionable and earned: never generic tips, totals without a comparison, or tonnage. A recommendation needs your pending proposal as its review_proposal action. At most 3 active insights across every AI, 5 posts a day, one open question. Fails on a dismissed topic.",
    input: home.PublishInsightInput,
    output: home.InsightWriteOutput,
  }),
  replacingWrite({
    name: "update_insight",
    title: "Update a Home finding",
    scope: "home:write",
    description:
      "Replaces your insight's words and figures in place, keeping its spot, or the current one of a series (weekly_check_in, before_training …). Same checks as publish_insight.",
    input: home.UpdateInsightInput,
    output: home.InsightWriteOutput,
  }),
  replacingWrite({
    name: "resolve_insight",
    title: "Resolve a Home finding",
    scope: "home:write",
    description:
      "Ends your insight with a one-line outcome, such as when the lifter acted on it or it no longer holds. It leaves the AI stack.",
    input: home.ResolveInsightInput,
    output: home.ResolveInsightOutput,
  }),
];
