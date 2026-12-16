# RFC 0016: Home as a training journal

Status: Accepted (12 Dec 2026). Amended (12 Dec 2026): insight kinds, one action per insight, lifter stages, the Calendar widget. Amended (13 Dec 2026): Home leaves out the Today card while a workout runs. Parts 1, 2 (the grid) and 7 replaced by [RFC 0027](0027-home-as-a-summary.md) (16 Dec 2026).

## Summary

Home is the screen a lifter sees most, and today it answers one question: what am I doing today? A lifter three months into a program also wants to know whether they are getting stronger, whether they are training enough, and what has changed since last week. Their connected AI can already read the whole training record and save weekly reports, but it has nowhere on the phone to say "this deserves your attention" between reports. A Home that tries to answer every question from day one shows a beginner a wall of empty charts; a Home that an AI can rearrange stops belonging to the lifter.

This RFC makes Home three layers with three owners in one scrolling screen. **Today**, owned by Topset, is the workout card that opens Home and is never moved or removed. **My widgets**, owned by the lifter, are native widgets from a small built-in library, placed, resized, stacked and removed with the same gestures as the iPhone Home Screen. **AI insights**, owned by the connected AI, are short findings drawn from nine native templates, published through four new MCP tools into one AI stack, with numbers Topset computes and validates. The lifter can pin, dismiss or silence any insight, and the server, not the AI's goodwill, refuses to bring back what was removed. Topset decides when an insight is due; the AI's own app wakes the AI on a schedule the lifter sets up there, because the protocol forbids a server from starting the AI itself.

## Problem

People act on information they asked for and arranged themselves more readily than on information a system chose for them. In a study of menus whose top items were fixed, chosen by the user, or chosen by the system from usage, the system-chosen version was the slowest, and 55% of participants preferred the version they arranged themselves [[1]](#sources). Guidelines for AI features drawn from 20 products and 49 practitioners say the same in other words: let people invoke, dismiss and correct an AI's output efficiently, update and adapt cautiously, and remember what was dismissed [[2]](#sources) [[3]](#sources).

### A fixed Home cannot grow with the lifter

`apps/ios/Packages/TopsetKit/Sources/Home/` holds 19 Swift files that draw one fixed column: the state of today (`HomeToday.swift`, six cases from no program to rest day), the week, last night's sleep and a lift. A first-week lifter and a two-year lifter see the same pieces, so one sees empty charts and the other sees too little. The platform's widget guidelines say that sparse layouts make a widget look unnecessary and dense ones stop being glanceable [[4]](#sources). The fix is to add a piece only when it has enough data to answer its question, and to let the lifter choose among the pieces that qualify.

### Who controls a widget is unclear once an AI can write to Home

The AI already writes proposals, notes and reports, and each is attributed and reviewed (`packages/schema/src/notes.ts`, `changes.ts`). Home has no such rules. Without them, an AI that runs every Monday will re-add the bench press chart the lifter removed last Monday, because nothing tells it the chart was removed and nothing stops it. Research on mixed-initiative systems names the cost of a poor guess and the need for easy dismissal as the two factors that decide whether automation helps [[3]](#sources); the guidelines add that a system should remember recent interactions and convey the consequences of the user's actions [[2]](#sources).

### An AI only acts when something wakes it

Topset's AI is the lifter's own AI chat app, connected over MCP. The protocol lets a server ask the AI for a completion only inside a request the AI made, and a final specification change forbids a server from starting one on its own [[5]](#sources). Topset therefore never starts a check-in: the lifter runs the prompt, or schedules it in their AI's app. Each app's scheduler differs in plans, limits and which connectors a scheduled run can use [[6]](#sources) [[7]](#sources) [[8]](#sources). Daily, weekly and monthly insights need a design that works with that, and that treats silence as a correct outcome when nothing changed.

### Every number must still be Topset's

The server computes e1RM, sets, records and readiness inputs, and the AI writes words (the server instructions in `apps/api/src/mcp/instructions.ts` say so to every model). Reports already follow this: the AI sends lift ids and text, and Topset freezes the figures. An insight that lets the model type "your deadlift is up 21 lb" breaks the rule the moment the model rounds or misreads.

### People already know how to edit a screen of widgets

On iPhone, a long press opens a widget's menu with Edit Widget, its sizes and Remove; edit mode lets people drag, resize by a handle in the widget's corner, drop one widget on another to make a stack, and add widgets from a gallery with previews [[9]](#sources) [[10]](#sources). A Home that invents its own editing model asks people to learn a second one.

## Goals

1. **Training is always one tap away.** In every Home state and with any layout from 0 to 20 items, Start is visible without scrolling, and while a workout runs, the workout bar above the tabs resumes it. Checked by a UI test over layout fixtures.
2. **The AI cannot undo the lifter's choices.** Publishing to a dismissed topic, a removed series or a full stack fails with a named error. Checked by API tests.
3. **The AI never moves the lifter's widgets.** No MCP tool writes the layout; an insight enters only the AI stack. Checked by an API test that publishing leaves `home_layouts` unchanged.
4. **Every number in an insight is Topset's.** An insight whose text quotes a load, rep count or e1RM not present in its resolved figures is rejected. Checked by validation tests.
5. **Home grows with the lifter.** For each stage fixture (new, first workout, first week, established, AI connected) the default layout matches the table in part 2. Checked by unit tests of eligibility.
6. **Silence is cheap.** When nothing is due, one `get_home_context` call ends the AI's run, inside the 300 ms MCP read budget ([RFC 0008](0008-instant.md)).
7. **Editing works without dragging.** Every edit-mode action is reachable from a menu and from VoiceOver actions. Checked by `pnpm ios:sweep` on edit mode.
8. **Home stays inside the Instant budgets.** Home with 20 items reaches a usable first frame within 600 ms of a cold launch, a drag or resize in edit mode keeps main-thread work under 8 ms per frame, and `publish_insight` answers within the 500 ms MCP write budget ([RFC 0008](0008-instant.md)). Widget figures (e1RM series, set counts, heatmaps) are computed once into Home's snapshot when the data changes, never in a view's `body`. Checked by new rows in `perf-budgets.json`, measured by `pnpm ios:perf` and the API's MCP timing tests.

## Proposal

The parts are ordered by what the rest depends on. Today's guarantee comes first because it constrains every layout; the ownership rules come before the tools because the tools exist to carry them out; scheduling and editing build on both.

![Home on an iPhone in three layers. At the top, the Today card, labelled Topset. Below it, a two-column grid of small, medium and large widgets, labelled Lifter. Among them, one AI stack showing the top insight with page dots, labelled Connected AI. Arrows show the AI publishing only into the stack and the lifter pinning an insight out of the stack into the grid.](assets/0016-home-layers.svg)

### 1. Today comes first and stays outside the layout

Today's workout is the first card on Home, above the widgets, and it scrolls with them. An earlier design pinned it above the tab bar for thumb reach, but there it covered the widgets behind it, so it moved into the page. That card is not part of the layout data: it cannot be moved, resized, stacked or removed, and edit mode shows it dimmed with a lock. Its content is `HomeToday`'s state, extended with the states the new layers need: program finished (block review and next program), workout underway, and workout done.

While a workout is underway, the workout bar above the tab bar already shows its rest timer and next set and opens it again with one tap, so Home leaves out the Today card and shows only the widgets; a second Resume on the page would say the same thing twice. Every other start point (a program, a program day) steps aside the same way. The AI stack collapses to its title row; nothing animates. Interruption research finds content judged unimportant is dismissed and that interruptions mid-task are the most disruptive [[11]](#sources), and the mixed-initiative principles ask a system to defer what would distract [[3]](#sources).

### 2. A small built-in library, each widget answering one question

A widget is a native SwiftUI view (SwiftUI is Apple's declarative UI framework, comparable to React components) in one of three sizes on a two-column grid: **small** (one column, one row), **medium** (two columns, one row) and **large** (two columns, two rows). These match WidgetKit's system families [[4]](#sources), so a view written for Home can later serve the Home Screen widgets of [RFC 0014](0014-health-and-glances.md).

| Widget      | Question it answers            | Small                   | Medium                      | Large                  | Shown once              |
| ----------- | ------------------------------ | ----------------------- | --------------------------- | ---------------------- | ----------------------- |
| Strength    | Am I getting stronger?         | Est. 1RM                | Loaded bar, next plate      | 12-week line           | 1 workout with the lift |
| Week        | Am I training enough?          | 3 of 4 sessions         | Week discs                  | Sessions with top sets | A program or 1 workout  |
| Calendar    | When did I lift?               | This week's days        | One week, pages back        | Four weeks             | 1 workout               |
| Records     | What did I beat?               | Latest record           | Last three                  | Record history         | 1 record                |
| Volume      | Is each muscle getting enough? | Hard sets this week     | Three groups vs target      | Every group vs target  | 1 full week             |
| Program     | Where am I in the block?       | Week 3 of 8             | Block bar and phase         | Next three sessions    | An active program       |
| Consistency | Do I show up?                  | Days trained this month | Month heatmap               | Three months           | 2 weeks                 |
| Recovery    | Am I sleeping enough?          | Last night's sleep      | Sleep and HRV vs your usual | Four-week trend        | Health and 7 nights     |
| Bodyweight  | Where is my weight heading?    | Latest                  | Trend                       | 12-week chart          | Health and 3 weigh-ins  |
| Goals       | How far to my target?          | 19 lb to go             | Milestone bar               | Up to three goals      | A goal                  |

Volume counts hard sets, never tonnage. Recovery shows sleep and HRV against the lifter's own usual and never a score. A goal is a new lifter-owned record (a lift and a load, or a bodyweight) that a Milestone insight can also offer to create.

The Calendar widget is one simple week: a filled day is a day lifted, ‹ and › page back through earlier weeks, and a tap opens History on that day. It never shows lift or program names, so long names cannot crowd it; every widget keeps a name to one line and ends it with an ellipsis.

Each widget reads as one short sentence: a label, a picture, one number and a verdict of at most three words. Colour follows meaning. The data colour says what is drawn (training blue, sleep indigo, HRV pink, body purple); the status colour says what it means and always comes with a glyph and words (up or on track green, attention orange, neutral grey, never red). Gold appears only as an event background for 24 hours: a record, a goal reached, a block done. A widget with too little data shows its shape dashed, one sentence and at most one button that fixes it.

Home grows by eligibility, and the starting set depends on the lifter's stage, which Topset derives from the log: **beginner** (new, or fewer than 12 workouts) starts with Week and Calendar and grows into Strength and Records; **building** starts with Week, Strength and Records; **advanced** (said advanced in setup and at least 36 workouts) starts with Week, Strength, Volume and Program. Until the lifter edits Home for the first time, Topset appends each widget when it becomes eligible, at most one a day, in this order: Week, Calendar, Strength, Records, Program, Volume, Recovery. After the first edit, Topset never adds or moves a widget; newly eligible widgets carry a "New" mark in the gallery. This follows the evidence that layouts the user arranges beat layouts the system rearranges [[1]](#sources), while sparing a new lifter an empty screen. A brand-new lifter sees only Today (ask your AI for a program, build one, or start an empty workout) and one row to connect an AI.

### 3. The data model

Three records. The phone pushes the layout, goals and lifter actions on insights through the existing outbox; insights themselves arrive only through MCP. The phone pulls all three with the rest of its data.

```ts
const HomeItem = z.discriminatedUnion("kind", [
  z.object({ kind: z.literal("widget"), id, size: WidgetSize, widget: BuiltInWidget }), // { type: "strength", exercise_id }
  z.object({ kind: z.literal("insight"), id, size: WidgetSize, insight_id: InsightID }), // pinned by the lifter
  z.object({ kind: z.literal("stack"), id, size: WidgetSize, items: z.array(StackEntry).min(2).max(6) }),
  z.object({ kind: z.literal("ai_stack"), id, size: z.enum(["medium", "large"]) }),
]);
const HomeLayout = z.object({
  items: z.array(HomeItem).max(20),
  edited_at: Instant.nullable(),
  cadences: z.array(Cadence),
});

const Goal = z.object({
  id,
  ...rowMeta,
  target: z.discriminatedUnion("kind", [
    z.object({ kind: z.literal("e1rm"), exercise_id: ExerciseID, load: Pounds }),
    z.object({ kind: z.literal("bodyweight"), load: Pounds }),
  ]),
  status: z.enum(["active", "reached", "removed"]),
});

const Insight = z.object({
  id: InsightID,
  ...rowMeta, // author connection, created and updated times
  template: InsightTemplate, // part 4
  topic: z.object({ kind: TopicKind, id: z.string() }), // { kind: "exercise", id: "deadlift" }
  lifecycle: Lifecycle, // part 4
  headline: z.string().max(80),
  body: z.string().max(280),
  figures: InsightFigures, // resolved and frozen by Topset
  kind: InsightKind, // part 4, derived from the template
  action: InsightAction.nullable(), // one action, part 4
  question: InsightQuestion.nullable(),
  status: z.enum(["active", "resolved", "dismissed", "expired", "replaced"]),
});
```

Goals are created by the lifter, or by the lifter tapping a Milestone insight's Track this goal action, never by an AI directly; Topset marks a goal reached from the log. The layout is written only by the lifter, on the phone, and stored on the server so `get_home_context` can tell an AI what the lifter keeps. Insights are written only through MCP tools. Lifter actions on insights (seen, opened, pinned, dismissed, show less, answered) are events that arrive through the outbox, and dismissals become suppressions with an end date.

### 4. AI insights: templates, lifecycles and ownership

**Templates.** The AI chooses a template and supplies words, a topic and figure references; Topset resolves the references to numbers, freezes them as it does for reports, and draws the template natively.

| Template       | Purpose                        | Figures it takes                                       |
| -------------- | ------------------------------ | ------------------------------------------------------ |
| Observation    | Something worth noticing       | Up to two facts                                        |
| Trend          | How a metric is changing       | One series over a period                               |
| Comparison     | Two periods, lifts or programs | Two values on one axis                                 |
| Milestone      | Progress toward a target       | A metric and a target; Topset resolves it when reached |
| Recommendation | A specific action              | One fact and a pending proposal                        |
| Attention      | An emerging issue              | One series and a range                                 |
| Check-in       | A period summary               | A saved report                                         |
| Experiment     | The outcome of a change        | An accepted change and one metric since                |
| Question       | Something the log cannot know  | 2 to 4 answers and an optional note                    |

A figure reference names a metric Topset already computes (`e1rm`, `hard_sets`, `sessions`, `records`, `sleep`, `hrv`), its subject and a period, such as `{ metric: "hard_sets", muscle_group: "back", period: "this_week", compare: "last_week" }`.

**Kinds.** The lifter never sees template names. Each template maps to one of five kinds, which sets the insight's mark and colour, and the lifter learns five words instead of nine:

| Kind         | Templates                                | Colour |
| ------------ | ---------------------------------------- | ------ |
| Next step    | Recommendation, Experiment               | Blue   |
| Heads up     | Attention                                | Orange |
| Win          | Milestone                                | Green  |
| Your numbers | Trend, Comparison, Observation, Check-in | Indigo |
| Ask          | Question                                 | Grey   |

An insight is shown only when it is the lifter's own, new, actionable, earned by enough data, and about now; generic tips, totals without a comparison and tonnage are refused by the templates' fields rather than by review. The lifter's stage tells the AI what to stress: a beginner hears about consistency and form of the week, an advanced lifter about stalls, fatigue and volume per muscle.

**One action.** Every insight ends in at most one action, drawn as a full-width row under the card: Review change (a Recommendation's pending proposal), Keep or undo (an Experiment's accepted change), Open the exercise, Track this goal, Read check-in, See the sessions, or Ask the author. A Question's answers take the action's place as a segmented row of two to four buttons. Topset writes the action's label; the AI picks only the kind and its target. Not now, Pin, Show less and Dismiss live on long-press, as on every iPhone widget.

**Validation.** Inputs are strict, as for every tool. References must resolve with enough data for their caveats (a trend needs three exposures). Text passes the existing note linter (pounds only, no hype words). Every quantity in the headline or body must appear in the frozen figures, or the call fails with `unsupported_number`. The check parses the house notation (`225 × 5 @ 8`, with `×` or `x`, and `sets × reps` prescriptions), any number followed by `lb`, `pounds`, `reps`, `sets` or `%`, and any number next to `e1RM`, `max`, `RPE` or `@`. Counts of weeks or sessions are compared against the figures' periods. A Recommendation must carry a pending proposal from the same connection, and its button opens that proposal's review: an insight never changes training, and every change still goes through `propose_*` and the lifter's acceptance.

**Lifecycles.** A **temporary** insight carries an end date at most seven days away and expires at its local end. A **recurring** insight belongs to a series (`weekly_check_in`, `before_training`) and each update replaces it in place, keeping its position; if a period passes with no update it leaves the stack, and a pinned one says when it was last updated. A **persistent** insight stays until the AI resolves it, Topset resolves it (a milestone reached), or the lifter removes it; unpinned, it leaves the stack after 28 days without an update. Saving a weekly report with `save_report` also updates the author's check-in series, so the existing weekly prompt needs no new call. The update follows the same rules as `publish_insight`: it runs only when the connection holds `home:write` and the series is neither removed nor suppressed, and a skipped update never fails the report; the result says whether Home was updated.

![Insight lifecycle. Publish creates an active insight in the AI stack. From active: update keeps it active; the lifter can pin it into the grid; resolve, expiry or a missed period ends it; dismiss ends it and blocks its topic for 28 days; show less blocks its template for that kind of topic for 90 days; removing a recurring series blocks the series until the lifter adds it back.](assets/0016-insight-lifecycle.svg)

**Ownership.** The lifter's actions are rules the server enforces on every connection:

- **Pin** moves an insight from the stack into the grid. The AI may still update or resolve it, but never move or remove it.
- **Dismiss** ends this finding and blocks its topic for 28 days, whatever the template (`suppressed`, with the date it lifts). A lifter who dismisses a deadlift Observation does not want a deadlift Trend the next day; narrowing by template is what Show less is for.
- **Show less like this** blocks the template for that kind of topic, such as comparisons about muscle groups, for 90 days. Both are listed in Settings, where the lifter can lift them early.
- **Remove** on a recurring insight stops its series; publishing to it fails until the lifter adds the series back from the gallery.
- **Ask** opens the author's app with a prefilled prompt naming the insight, using the existing Ask your AI links. Tapping the card opens its detail, which shows the figures and the workouts behind them.

**Limits.** At most three active, unpinned insights per lifter across all connected AIs, with the top one visible and the others a swipe away. A full stack fails with `stack_full` and lists the active insights, so the AI updates or resolves one before adding another. Each connection may publish five insights a day and keep one open Question. Insights send no notification, as reports send none: they wait on Home.

### 5. Four MCP tools and one scope

| Tool               | Kind  | What it does                                                                                                                                                                                         |
| ------------------ | ----- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `get_home_context` | Read  | What the lifter keeps on Home (widgets by type and subject), active insights from every AI, suppressions, lifter feedback and answers since this connection last asked, what is due, and limits left |
| `publish_insight`  | Write | Validates, resolves figures and adds one insight to the AI stack                                                                                                                                     |
| `update_insight`   | Write | Replaces an insight's words and figures, or the current one in a series                                                                                                                              |
| `resolve_insight`  | Write | Ends an insight with an outcome of 140 characters or less                                                                                                                                            |

The templates, their fields and limits are a resource, `topset://insight-templates`, and the tool descriptions, because a model reads tool descriptions on every call and a separate listing tool adds a round trip for fixed content. Feedback is part of `get_home_context` rather than its own tool so that one read precedes every write. Writes need a new scope, `home:write` ("Post findings to your Home"), offered ticked on the existing consent screen; a connection without it can read Home but not post to it. The box sets a per-connection switch, Post findings to Home, that the lifter can turn on or off later in the app without signing in again, the same way health sharing works. Signing in again is no way to change it, because the sign-in provider skips the consent screen for an app that was already approved; connections approved before the scope existed start with the switch on. The word "insight" keeps these apart from the lifter's widgets and from the Home Screen widgets of [RFC 0014](0014-health-and-glances.md).

### 6. Topset decides what is due; the AI's app wakes the AI

The lifter chooses cadences in Settings › Home › Your AI: before training, after training, weekly, monthly and end of block, with weekly and end of block on by default. `get_home_context` returns `due`, computed by Topset from the log: before training when today has a planned session and none has started; after training when a workout finished since the connection last ran; weekly, monthly and block when the period ended and the series has no update. When `due` is empty, the run ends.

A new MCP prompt, `home_check`, carries the instructions for one run. The lifter schedules it once a day in their AI's app, in the morning; one daily run covers every cadence because Topset, not the schedule, decides what is due. The server instructions also tell any conversation to call `get_home_context` once and offer whatever is due. The app's setup sheet shows the steps for each connected AI, with the prompt to copy.

| AI app  | Scheduled runs                                                    | Can a run use Topset?                                                                                            |
| ------- | ----------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Claude  | Hourly, daily or weekly; run remotely; paid plans [[6]](#sources) | Yes: scheduled tasks use the lifter's connectors                                                                 |
| ChatGPT | Up to hourly; 3 to 15 active tasks by plan [[7]](#sources)        | Not documented for custom connectors; the setup sheet marks it unverified and offers the prompt to run in a chat |
| Gemini  | Up to 10 schedules [[8]](#sources)                                | Only connected Google apps; insights arrive when the lifter chats                                                |

The table names the three AI apps that connect to Topset today, because whether a scheduled run can reach Topset differs by app and decides what each setup sheet offers.

After training is the one cadence a daily run serves late. The workout summary's Ask your AI button runs the same check in the chat at once.

### 7. Editing with the iPhone's own gestures

- **Long press** on a widget opens its menu: Edit Widget, the sizes it supports, Edit Home and Remove, as on the Home Screen [[9]](#sources) [[10]](#sources). An insight's menu adds Not now, Pin, Show less like this and Dismiss.
- **Edit mode** starts from Edit Home or a long press on empty space. Widgets jiggle (with Reduce Motion, a still outline instead), a minus badge removes with an undo toast, a corner handle snaps between sizes, and Done ends it.
- **Drag** reorders. On iOS 26 this uses `draggable` and `dropDestination`, SwiftUI's drag-and-drop modifiers; on iOS 27 the system's `reorderable` and `reorderContainer`, which draw the placeholder and report the move, are used behind an availability check [[12]](#sources) [[13]](#sources). Dropping a widget on one of the same size makes a stack of up to six.
- **Stacks page sideways** with dots. The Home Screen swipes stacks vertically, but Home itself scrolls vertically, so a vertical swipe would fight the scroll.
- **The gallery** is a sheet from the plus button: search, then Training, Strength, Body and Your AI sections. Each widget pages through its sizes with the lifter's own data; ineligible ones say what unlocks them. Your AI lists the AI stack and the series each connected AI offers.
- **Every action has a non-drag path**: the long-press menu and VoiceOver actions (move up, move down, resize, remove). At the largest text sizes, small widgets take a full row.

Every edit writes the layout to the phone's database and the screen updates from that write ([RFC 0008](0008-instant.md)); insights arrive with the pull that already runs on foreground and every 60 seconds.

### 8. Where the code lives

The `Home` target holds the layout, the widget and insight views, edit mode, the gallery and the insight detail screen. `Store` gains `HomeLayout`, `Insight` and `Goal` models and three outbox kinds (layout, goal, insight event). The schema gains the records above in `packages/schema/src/home.ts`. The API gains `home_layouts` (one row per athlete), `goals`, `insights`, `insight_events` and `suppressions`, the routes `GET` and `PUT /v1/home/layout`, `GET /v1/goals` and `PUT /v1/goals/{id}`, `GET /v1/insights` and `POST /v1/insights/{id}/events`, and the four tools. `get_home_context` lists active goals so an AI can write Milestones against them. No new Swift target, package or dependency: widget views move to `DesignSystem` when the `Widgets` target first reuses one ([RFC 0002](0002-architecture.md)).

## Research

### Sources

1. [Findlater and McGrenere 2004, A Comparison of Static, Adaptive, and Adaptable Menus](https://www.cs.ubc.ca/labs/edapt/papers/findlater2004.pdf). Peer-reviewed, CHI 2004; 27 participants.
2. [Amershi et al. 2019, Guidelines for Human-AI Interaction](https://www.microsoft.com/en-us/research/publication/guidelines-for-human-ai-interaction/). Peer-reviewed, CHI 2019; 18 guidelines tested by 49 practitioners on 20 products.
3. [Horvitz 1999, Principles of Mixed-Initiative User Interfaces](https://www.erichorvitz.com/chi99horvitz.pdf). Peer-reviewed, CHI 1999.
4. [Human Interface Guidelines: Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets). Official documentation.
5. [SEP-2260: Require server requests to be associated with a client request](https://modelcontextprotocol.io/seps/2260-Require-Server-requests-to-be-associated-with-Client-requests). Specification, status Final.
6. [Schedule recurring tasks in Claude](https://support.claude.com/en/articles/13854387-schedule-recurring-tasks-in-claude-cowork). Official documentation.
7. [Scheduled tasks in ChatGPT](https://help.openai.com/en/articles/10291617-scheduled-tasks-in-chatgpt). Official documentation.
8. [Schedule actions in Gemini Apps](https://support.google.com/gemini/answer/16316416). Official documentation.
9. [How to add and edit widgets on your iPhone](https://support.apple.com/118610). Official documentation.
10. [iOS and iPadOS 18: The MacStories Review, Home Screen](https://www.macstories.net/stories/ios-and-ipados-18-the-macstories-review/2). Secondary; describes resizing by context menu and by drag handle.
11. [Mehrotra et al. 2016, My Phone and Me: Understanding People's Receptivity to Mobile Notifications](https://discovery.ucl.ac.uk/1502364/1/CHI16.pdf). Peer-reviewed, CHI 2016; 20 participants, 10,372 notifications.
12. [Reordering items in lists, stacks, grids, and custom layouts](https://developer.apple.com/documentation/swiftui/reordering-items-in-lists-stacks-grids-and-custom-layouts). Official documentation; `reorderContainer` is iOS 27 and later.
13. [WWDC26 session 271, Build powerful drag and drop in SwiftUI](https://developer.apple.com/videos/play/wwdc2026/271/). Engineering report from the SwiftUI team.

### What we learned

1. A layout the user arranges is about as fast as a fixed one once learned and is preferred; one the system rearranges is slower [[1]](#sources). Topset therefore adapts only until the first edit.
2. Efficient dismissal and correction, cautious adaptation and memory of what was dismissed are the guidelines AI products most often break [[2]](#sources) [[3]](#sources). Suppressions make that memory the server's job.
3. Content judged unimportant is dismissed, and interruptions mid-task disrupt most [[11]](#sources). The stack limit and the focused workout form follow from this. The study is small and self-reported.
4. A server cannot start an AI completion on its own [[5]](#sources). Scheduling has to live in the AI's app or in a model Topset runs itself.
5. Claude's scheduled tasks use connectors and run with the computer off [[6]](#sources). ChatGPT's documentation lists only first-party apps for tasks [[7]](#sources), and Gemini's schedules use only connected Google apps [[8]](#sources). Because ChatGPT's documentation does not cover custom connectors in tasks, its setup sheet marks the scheduled path as unverified and offers the prompt to run in a chat; a verified scheduled run changes that sheet's copy, not this design.
6. Long press, edit mode, a resize handle, stacks by drop and a gallery with previews are the Home Screen's editing model [[9]](#sources) [[10]](#sources). SwiftUI's reorder modifiers arrived in iOS 27 [[12]](#sources) [[13]](#sources), so iOS 26 needs the older drag-and-drop path.

## Alternatives considered

**Keep Home fixed.** Its best case is simplicity: one designed screen with no layout engine. It cannot serve both a first-week and a two-year lifter, and it leaves the AI no place between weekly reports.

**Let the AI arrange Home.** Its best case is a screen tuned to what matters this week. It is the adaptive condition that tested slowest [[1]](#sources), and an AI that moves things teaches the lifter not to trust where anything is. The AI stack gives the AI one place instead.

**Let the AI send its own UI.** MCP Apps could let an AI draw anything. The result would not feel native, would load web content into the phone's most-used screen, and would put numbers back in the model's hands. Templates give each AI the same polished result.

**Topset runs its own model on a schedule.** Its best case is reliability: every cadence on time for every lifter, whatever their AI app supports. It means Topset pays for a model per lifter, picks the model, sends training data to a vendor the lifter did not choose, and becomes the built-in chatbot the product avoids. It is the revisit if few connected lifters set up a schedule.

**A separate `get_widget_feedback` and `list_widget_templates`.** Both are reasonable tools. Folding feedback into `get_home_context` makes one read precede every write, and templates are fixed content better served as a resource and tool descriptions.

**Insights as notifications.** A push reaches the lifter sooner. Reports already wait on Home by decision, and unimportant content pushed mid-task is the most disruptive kind [[11]](#sources).

**One column of full-width cards.** Simpler to lay out and to read with large text. It gives up the density and the familiarity of the Home Screen's grid; at the largest text sizes the grid becomes one column anyway.

## Tradeoffs and risks

- **Scheduling depends on the AI's app.** Lifters whose app cannot run a scheduled task with Topset get insights only when they chat. The setup sheet says so per app. Revisit with the Topset-run model if fewer than half of connected lifters keep a schedule.
- **The number check is strict.** It rejects any quoted load or count that is not in the figures, which may reject a correct sentence that cites a number the AI read elsewhere. The error names the number, so the AI can drop it or add the figure.
- **The layout engine is real work.** A two-column grid with three sizes, stacks and drag on two iOS versions is the largest piece of SwiftUI in the app. Every edit has a menu path, so the design does not depend on drag working perfectly on iOS 26.
- **Question answers are personal.** Each Question says which AI will see the answer before it is sent, and answers reach only connections that can read notes.
- **More tools in every chat.** Four tools grow the tool list each model reads. They are hidden from connections without `home:write`, except `get_home_context`.
- **Revisit** if lifters dismiss most insights, if three active insights proves too few or too many, or if the Home Screen's own editing model changes.
