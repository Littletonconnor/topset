// The home_check prompt and the topset://insight-templates resource (RFC
// 0016, parts 5 and 6). The prompt is what the lifter's AI app runs once a
// day on its own schedule; Topset decides what is due, so the same words
// serve every cadence, and a run with nothing due ends after one read.
import { KIND_OF_TEMPLATE } from "@topset/schema/insight.ts";
import { hasScope } from "../services/caller.ts";
import type { Caller } from "../services/caller.ts";

const KIND_NAMES = {
  next_step: "Next step",
  heads_up: "Heads up",
  win: "Win",
  your_numbers: "Your numbers",
  ask: "Ask",
} as const;

export function homeCheck(caller: Caller): string {
  if (!hasScope(caller, "home:write")) {
    return `Check my Topset Home.

Call get_home_context. This connection can't post to Home, so tell me in the chat, in at most 3 lines, anything in due worth knowing, with the numbers the tools return. If due is empty, say "Nothing new" and stop. Then say once that I can let you post by turning on Post findings to Home for you in Topset under You › AI connections.`;
  }
  return `Run the Topset home check.

1. Call get_home_context. If due is empty, stop: reply "Nothing due" and make no other call.
2. Read the feedback: never post again about a dismissed topic or anything in suppressions; act on any answer I gave.
3. For each item in due, read what it needs (get_training_summary, get_exercise_progress, get_program), then post at most one finding with publish_insight, or update_insight for a recurring series such as weekly_check_in. Respect limits: if stack_slots_left is 0, update or resolve one of yours first.
4. Post only what is mine, new, actionable and earned by the data: never a generic tip, a total without a comparison, or tonnage. Every number in your words must be in the figures you name. A recommendation needs a pending proposal you made first.
5. Resolve findings of yours that no longer hold with resolve_insight.

Reply with one line per post, or "Nothing new" when the data didn't earn one.`;
}

/** The templates resource: fixed content, built from the contract so it can't drift. */
export function insightTemplates(): string {
  const rows = Object.entries(KIND_OF_TEMPLATE)
    .map(([template, kind]) => `| ${template} | ${KIND_NAMES[kind]} |`)
    .join("\n");
  return `# Home insight templates

A finding on the lifter's Home. You pick a template, a topic and words; Topset resolves the figures and draws the card natively.

| Template | Kind the lifter sees |
| --- | --- |
${rows}

- **Words**: headline of 60 characters or less, one idea, number first where there is one: it shows as one row in Highlights; optional body of 280, the why shown when the lifter taps it. Every quantity (lb or kg, reps, sets, %, RPE, house notation, e1RM) must be in the figures, or the call fails with unsupported_number.
- **Figures**: up to 3 of e1rm (with exercise_id), hard_sets (optionally a muscle_group), sessions, records, sleep, hrv (health:read), each over this_week, last_week, last_28_days, this_block or last_block.
- **One action**: review_proposal (your pending proposal; an accepted one for an experiment shows Keep or undo), open_exercise, track_goal, read_report, open_history or ask_ai. Topset writes the label. A question has no action: 2 to 4 answers instead.
- **Lifecycle**: temporary (ends_on within 7 days), recurring (a series; updates replace it in place) or persistent (until resolved; unpinned, it leaves after 28 days without an update).
- **Limits**: 3 active findings across every AI, 5 posts a day per connection, one open question. A dismissed topic is blocked for 28 days for every template; show less blocks a template for that kind of topic for 90 days.
- **Only post** what is the lifter's own, new, actionable, earned by their data, and timely. Silence is a correct outcome.`;
}
