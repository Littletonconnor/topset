// The two reads about the lifter's body, spread into TOOLS in tools.ts.
import * as body from "./readBody.ts";
import { read } from "./toolContract.ts";
import type { ToolContract } from "./toolContract.ts";

export const BODY_TOOLS: readonly ToolContract[] = [
  read({
    name: "get_readiness",
    title: "Sleep and recovery",
    scope: "health:read",
    description:
      "Today's HRV, resting heart rate and sleep, each against the lifter's 30-day baseline, with which way they lean, plus recent days. Quote the inputs: Topset never shows lifters a readiness score. Needs health:read.",
    input: body.GetReadinessInput,
    output: body.GetReadinessOutput,
  }),
  read({
    name: "get_body",
    title: "Body weight and measurements",
    scope: "training:read",
    description:
      "Body weight, body fat and measurements over time: each one's latest entry, 7-day average, 4-week change and weekly averages. Read the weekly averages; one weigh-in is not a trend.",
    input: body.GetBodyInput,
    output: body.GetBodyOutput,
  }),
];
