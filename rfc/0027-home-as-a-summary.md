# RFC 0027: Home as a summary

Status: Accepted (16 Dec 2026). Replaces parts 1, 2 (the grid and its sizes) and 7 of [RFC 0016](0016-home-and-insights.md); its data model, insight rules and MCP tools stay.

## Summary

Home is the screen a lifter opens most, and it should answer three questions at a glance: have I trained enough this week, what am I doing today, and what changed. RFC 0016 answered the last two with a two-column grid of small, medium and large widgets that the lifter arranges with the Home Screen's own gestures. Apple's widget guidelines advise against exactly that: an app should not mirror its widgets' appearance inside itself. The grid also gave every piece equal weight, so nothing led the page.

This RFC makes Home a summary in the pattern of Apple's Health app. At the top, a week strip shows the days lifted this week against the days the program plans. Under it, Today's card lists the day's lifts with their starting weights and holds the page's one blue button. Then **Highlights**, sentences Topset writes from the log (a lift's estimated max moving, a record this week), with a connected AI's findings stacked above them. Then **Pinned**, the charts the lifter chose, one under another at full width, edited from a list. The server's layout record, the insight rules and the four MCP tools of RFC 0016 are unchanged.

## Problem

People monitor what they can see, and monitoring progress toward a goal raises the chance of reaching it: a meta-analysis of 138 experiments found that interventions that increased progress monitoring increased goal attainment, more so when progress was recorded or made visible [[1]](#sources). A lifter's most direct goal in a program is the week's planned days. Home showed that count only in a widget the lifter might have removed, and never against the specific days the program plans.

### Mirroring widgets inside the app

The widget guidelines ask apps not to mirror a widget's appearance within the app [[2]](#sources), because a widget is a glance at an app from outside it, sized for the Home Screen's grid. Inside the app, the same tiles waste space on fixed heights, repeat a label and an icon on every tile, and ask the lifter to manage sizes. RFC 0016's grid drew small, medium and large tiles with a jiggle edit mode, a resize menu and a gallery.

### No lead element

A summary screen works when one element leads and the rest follow in order of how often they are needed [[3]](#sources). Under the grid, the week, a lift's trend and an AI finding had the same weight and order the lifter happened to give them, and Today's card described a workout by its counts ("5 exercises · 15 sets") rather than its lifts.

### Editing by gestures the lifter rarely uses

A layout the user arranges is preferred to one the system arranges [[4]](#sources), and RFC 0016 keeps that choice. The Home Screen's editing model (drag, resize handles, stacks by drop) is heavy for a list that changes a few times a year. A list with reorder and delete controls, as in Health's Edit Pinned [[5]](#sources) and the platform's list editing [[6]](#sources), gives the same choice with controls every iPhone user knows.

## Goals

1. **The week leads.** The week strip is the first thing on Home in every state, counts days lifted (two workouts on one day count once), and marks every planned day, lifted or not. Checked by unit tests of the week's plan.
2. **Nothing red.** A planned day that passed without a workout keeps its mark and dims, and the week is never drawn in red. Checked by the same tests.
3. **Today names its lifts.** A day still to start lists up to five lifts, each with its sets, reps, RPE and starting weight from the lifter's own sets.
4. **Highlights work without AI.** Topset's own highlights need no connection; a connected AI's findings join them and take no space when there are none. Checked by unit tests of the highlights.
5. **Pinned keeps the lifter's choices.** The layout record is unchanged, so every existing layout loads; the AI stack and the week stay out of Pinned; moving one chart leaves every other item in place. Checked by unit tests of the move.
6. **Instant.** Every figure is worked out when Home's data is rebuilt, never in a view's body, inside the budgets of [RFC 0008](0008-instant.md).

## Proposal

### 1. The week leads Home

The seven days of the current calendar week, Monday first, sit at the top of Home on the page itself, under the title, not in a card: a card there read as one widget among many, and a week strip is how Fitness and Calendar draw a week. Each day is a disc with its letter: filled blue for a day lifted, a blue ring for today, a grey ring for a day the program plans. A planned day that passed without a workout keeps its grey ring and its letter dims. Nothing else sits with the days: no title, count, verdict, date range, chevron or key, because any line of text under the discs made the strip read as cluttered. The discs say the week at a glance; VoiceOver reads the count of days lifted against the days planned and its verdict ("2 of 4 days lifted this week. On track"). A program on any days counts against its days a week; with no program, the count is of days alone. A tap opens History. The strip is drawn by SwiftUI views and SF Symbols, Apple's system icons, like the rest of the app ([RFC 0026](0026-quiet-and-native-design.md)).

### 2. Today's card lists the lifts

Today's card stays Topset's and stays out of the layout. For a day still to start it lists the day's lifts, each with its exercise drawing, name, prescription and starting weight, five at most with the rest counted, above the one blue button. Over the title, one line gives the week of the block and how long the day takes ("Week 3 of 8 · ~55 min"): the page is already titled Today, and the lifts listed need no count. Once today's workout is done, or the week's last on any days, the card becomes the next workout: its weekday and length over its name ("Next: Tuesday · ~55 min"), its lifts with their starting weights, and a quiet button to start it early. What was lifted today is in History, so the card never repeats it. Home leaves the card out while a workout runs, as RFC 0016 decided.

What waits for the lifter's answer follows Today's card as one card with a row each: a week's check-in, then each draft from an AI, every row a mark, what it is, one line and a small button. Drawn as a card each, two or three things waiting pushed the workout's own Start off the first screen and read as louder than it. A page has one solid blue button, Start, so the Friends invite's button is tinted.

### 3. Highlights

Highlights are sentences: "Back squat est. max is up 10 lb", "New record on Bench press". Topset writes them from the data Home already builds: the main lift's estimated max when it moved 2.5 lb or more over the 12-week window, and the newest record when it is less than a week old. In a month's first week they lead with last month's recap, or in January the year's, until it is opened (RFC 0030, part 8). A connected AI's findings appear above them in the AI stack, with RFC 0016's swipe, pin and dismiss rules. With nothing to say, the section takes no space.

One highlight is the month's challenge, set by Topset with no AI and no friends: "Train 14 days in December", then "9 so far · 5 to go". It appears once a full month is logged. The target comes from the days trained in up to three months before: Easy is that average, Challenging one day more (the default), Stretch three more, never under 4 days or past the month's length. A long press changes the size, kept on the phone.

### 4. Pinned, edited from a list

Pinned holds the charts and findings the lifter pinned, full width, in their order, each card as tall as what it shows, its title in ink with only its symbol in the data colour, with Edit beside the title and a row to every lift and chart in History under them. Edit Pinned is a sheet with the pinned items in a list to drag or delete and every other chart under them to add with one tap, the ready ones first. A long press on a chart offers Move up, Move down, Edit Pinned and Remove. Every change writes the existing layout record at once; the record's sizes stay, and a small chart draws at full width. Until the lifter's first edit, Topset adds charts as they become ready, as RFC 0016 decided.

Every pinned card is built the same way, so a lifter learns one and reads them all. Its name is the same on the card, in Edit Pinned and in menus, in plain words: Sets per muscle, Records, Program, Days trained, Sleep, Body weight, Goal, Wilks. Under the name comes one number, no larger than Today's own title, at most one picture and one verdict line at the foot that says what the number means for the lifter in words, such as "3 more sets for chest" or "Down 2.1 lb since Nov 28". A neutral verdict is plain words with no symbol, because a dash before words reads as a minus sign. A card that opens something ends its name line with a chevron, and a verdict never repeats what the number already says, so Program shows "Week 3 of 8" with no weeks-left line. Sets per muscle shows each muscle against the low end of its weekly range, never one total across muscles, counts only hard sets as the training summary does, keeps a muscle trained in the last four weeks at 0 rather than dropping it, shows last week in the past tense until the week's first workout ("Chest came up 3 sets short"), since a list of zeros on a Monday says nothing, and opens the sets per muscle info sheet when tapped. Records names the lift first and the set under it, because a set means nothing before its lift.

Between Highlights and Pinned sits Friends (RFC 0030): an invite card before the first friend, then a section that can't be hidden: a Challenges row and a Friends row. `Home` doesn't import `Friends`; `AppFeature` hands Home the section as a view, the way History takes the month recap.

### 5. Where the code lives

All of it is in the `Home` target, apart from the Friends section, which `Friends` owns. No new target, dependency or server change.

## Research

### Sources

1. [Harkin et al. 2016, Does monitoring goal progress promote goal attainment? A meta-analysis of the experimental evidence](https://eprints.whiterose.ac.uk/91437/). Peer-reviewed, Psychological Bulletin; 138 studies, more than 19,000 participants.
2. [Human Interface Guidelines: Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets). Official documentation; "Avoid mirroring your widget's appearance within your app."
3. [WWDC20 session 10103, Design great widgets](https://developer.apple.com/videos/play/wwdc2020/10103/). Engineering report from Apple's design team on glanceable, focused content.
4. [Findlater and McGrenere 2004, A Comparison of Static, Adaptive, and Adaptable Menus](https://www.cs.ubc.ca/labs/edapt/papers/findlater2004.pdf). Peer-reviewed, CHI 2004; 27 participants.
5. [Use the Health app on your iPhone or iPad](https://support.apple.com/104997). Official documentation; Summary, Pinned and Highlights, and editing Pinned.
6. [Human Interface Guidelines: Lists and tables](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables). Official documentation; reordering and deleting rows in edit mode.

### What we learned

1. Making progress visible raises goal attainment [[1]](#sources); the week against its plan is the progress a lifter checks most, so it leads.
2. Widgets belong outside the app [[2]](#sources) [[3]](#sources); inside it, full-width cards and sentences read faster than tiles.
3. Letting the lifter choose what is pinned keeps RFC 0016's finding that arranged layouts are preferred [[4]](#sources), and Health shows the same choice made from a list [[5]](#sources) [[6]](#sources).

## Alternatives considered

**Keep the grid.** It keeps familiar Home Screen gestures and the most density. It mirrors widgets inside the app against the guidelines [[2]](#sources) and leaves the page without a lead.

**One screen with no scroll.** A fixed page of the week, today and one estimated max, nothing to customise. It is the fastest glance, but it cannot hold a connected AI's findings or a lifter's other charts.

**Fitness-style tiles of one size.** A summary of equal tiles edited from a list. It keeps tiles inside the app, the pattern the guidelines advise against, at one size instead of three.

## Tradeoffs and risks

- **Less density.** Full-width charts show fewer per screen than the grid. Highlights carry the changes that matter, so Pinned is for reference.
- **Saved sizes go unused.** The layout record keeps small, medium and large for every item; Home draws small as full width. The server contract does not change, so a later design can use them again.
- **Highlights are few.** Two kinds to start. More kinds (a stall, a deload due) are added in `HomeHighlight` with a test each.
- **Revisit** if lifters remove most pinned charts, or if the week strip's verdicts read as pressure rather than progress.
