# RFC 0029: Block goals and weekly check-ins

Status: Accepted (2026-12-18). Extends [RFC 0028](0028-coaching-that-learns-each-lifter.md) parts 2, 6 and 7, and changes its block check-in: program changes no longer wait for a block's end.

## Summary

A lifter who trains to a program wants to know two things each week: whether the block is working, and what to do next. Today Topset answers neither in one place. Its Reports page lists weeks with set counts, and the block check-in of RFC 0028 appears once, in a block's last week. Goals the lifter can see and measure, with progress checked against them often, are among the most reliable ways people reach a target [[1]](#sources)[[2]](#sources)[[3]](#sources).

This RFC gives every block a **goal on each main lift, written as a set** (squat 260 × 5 by the block's end), suggested from the lift's pace and changed by the lifter. It replaces the Reports page, the weekly summary and the separate block review with one **check-in**: a page built on the phone after each week, with no AI, that says how each goal is going, the set to hit next week, and at most three highlights, each with its next step. The last week's check-in also holds the next block's changes. The lifter's AI may add its take and up to two suggestions to the same page.

## Problem

Progress that is not measured against a target is hard to act on. Monitoring progress raises the chance of reaching a goal, more so when the progress is recorded and shown back [[1]](#sources). Topset already computes each lift's pace and every number a coach would use, but shows them in places the lifter must assemble.

### Reports describe the past, not the target

The Reports page shows working sets per week and, when an AI saved one, a written review. Without an AI a week reads "4 sessions · 52 sets". Nothing says whether that was enough, or what the next week should hold. A lifter who never connects an AI gets the least from it, against RFC 0001.

### Estimated maxes are hard to read as goals

Topset compares lifts by estimated one-rep max (e1RM). Lifters train sets, not maxes, and a goal of "e1RM 305" asks them to translate. A set (260 × 5) is the unit the workout already shows, so the goal and next week's target read the same way.

### Program changes wait for a block's end

Under RFC 0028, changes to sets per muscle and swaps wait for the block check-in. A muscle that stopped responding in week 2 of a 6-week block keeps the same sets for four more weeks. Weekly review is how adaptive coaching tools adjust targets [[4]](#sources)[[5]](#sources), and a week is long enough for a trend in sets the lifter rated honestly.

## Goals

1. A lifter with no AI sees, every week, each goal's status, how far it has to go and next week's set. Checked by the check-in fixtures and the no-AI screen tests.
2. Every number on the check-in comes from shared fixtures that TypeScript and Swift both run (`block-goals.json`, `check-in.json`).
3. A check-in shows at most three highlights, decisions first, and does not repeat one the lifter has seen unless it changed. Checked by `check-in.json`.
4. One page replaces three: Reports, the weekly summary and the block review leave the app.

## Proposal

### 1. Goals are sets, compared by estimated max

A goal is a set to hit by the block's end, its reps all out. Underneath, Topset compares the goal and every logged set by e1RM, so 270 × 3 counts toward 260 × 5; the lifter only reads sets. The lifter's best e1RM is shown as a set at the goal's reps ("250 × 5 now"), rounded down to the lift's load step.

Topset suggests each goal when a block starts: the block-start e1RM projected to the block's end at the lift's pace (RFC 0028 part 2), never below zero, written as a set at the bottom of the lift's rep range (at most 10 reps), and at least one load step above the start. A first block suggests after two weeks of logs, when pace has data. The lifter changes any goal by typing a weight and reps; the sheet shows the pace the goal needs beside the lift's own pace.

Goals are stored as the lifter's own goals (`LifterGoal`, kind `lift_set`, with the program and the block's end date) and sync like any goal. An AI never writes one.

### 2. Status by rule

Each week a goal is one of five statuses. Expected progress runs in a straight line from the block-start e1RM to the goal's e1RM over the training weeks.

- **Reached**: the best e1RM since the block began is at or past the goal.
- **Flat**: the lift has stalled (RFC 0025: pace at or under zero for three sessions).
- **On pace**: within 1% of the goal's e1RM of the line. Day-to-day strength varies by a few percent [[6]](#sources), so a tighter band would call noise a trend.
- **Ahead** or **behind**: outside that band. Behind counts whole weeks, the gap over the weekly gain.

The check-in's verdict counts them ("3 of 4 goals on pace"). Next week's set is the progression target the workout already shows, so the check-in and the workout never disagree.

### 3. Highlights, decisions first

Eight rules pick what a check-in leads with, in this order: the four that can change the program, then what happened.

1. A goal behind on two check-ins in a row: what would help (more sets for its muscle, a swap, or a new goal).
2. A muscle whose lifts went flat: two more sets a week, inside its band (RFC 0028 part 6).
3. The same weights rated at least one RPE harder on average, across two or more lifts: a lighter week now rather than at the block's end, as fatigue-driven deloads recommend [[7]](#sources).
4. A muscle that went flat while its ratings climbed: two fewer sets.
5. A stalled lift, and the lighter set progression builds back from.
6. A short week. After two in a row, another week for the block.
7. New records.
8. A goal reached with two or more weeks left: a higher goal where its pace points.

The check-in shows the top three not yet seen; the rest are one tap away. Each highlight has a key that carries the value that moves (weeks behind, sets, the set), so one seen last week returns only when it changed. Highlights carry ids and numbers, never words, so the phone writes them in the lifter's unit.

### 4. Changes from any check-in

A highlight's next step opens the same review as every program change: the edit, its reason and Undo. This replaces RFC 0028's rule that program changes wait for the block check-in. Loads and reps still move on their own each session. The last week's check-in holds the next block's changes, as the block check-in did; answered or not, the next block starts the day after the end.

### 5. The lifter's AI adds to the page

Topset never starts an AI conversation. When an AI is connected, the check-in offers to ask it about the week. The AI reads the same figures over MCP, saves its take with `save_report`, and may propose at most two changes with `propose_program_change`. Its paragraph sits under the verdict; its proposals wait for review. Nothing is drawn in the chat.

## Research

### Sources

1. [Harkin et al. 2016, Does monitoring goal progress promote goal attainment? A meta-analysis](https://eprints.whiterose.ac.uk/91437/). Peer-reviewed (Psychological Bulletin), 138 studies; accepted manuscript read.
2. [Epton et al. 2017, Unique effects of setting goals on behavior change: systematic review and meta-analysis](https://pubmed.ncbi.nlm.nih.gov/29189034/). Peer-reviewed; abstract read.
3. [McEwan et al. 2016, The effectiveness of multi-component goal setting interventions for changing physical activity behaviour](https://researchportal.bath.ac.uk/en/publications/the-effectiveness-of-multi-component-goal-setting-interventions-f/). Peer-reviewed meta-analysis (Health Psychology Review); abstract read.
4. [MacroFactor, Introduction to check-ins and coaching modules](https://help.macrofactorapp.com/en/articles/247-introduction-to-check-ins-and-coaching-modules). Official docs.
5. [Stronger by Science, Welcome to MacroFactor](https://www.strongerbyscience.com/welcome-to-macrofactor/). Industry report from the team that built the weekly adjustment.
6. [Swinton et al. 2018, A statistical framework to interpret individual response to intervention](https://pmc.ncbi.nlm.nih.gov/articles/PMC5985399). Peer-reviewed (Frontiers in Nutrition).
7. [Bell et al. 2023, Deload Delphi consensus](https://pmc.ncbi.nlm.nih.gov/articles/PMC10511399/). Peer-reviewed.

Sources 2 and 3 were read as abstracts.

### What we learned

1. Monitoring progress toward a goal improves attainment, and more when progress is recorded or shown back [[1]](#sources). A weekly page that says where each goal stands is that record.
2. Setting a goal has a reliable, modest effect on behaviour on its own [[2]](#sources)[[3]](#sources); goals with feedback do better than goals alone [[3]](#sources).
3. Adaptive coaching tools review on a weekly cadence and adjust targets from the trend, not from one day [[4]](#sources)[[5]](#sources).
4. Measured performance varies from day to day, so a change smaller than that variation should not be read as a response [[6]](#sources). This is why goals have an on-pace band and a goal behind once is not yet a decision.
5. Coaches time lighter weeks by fatigue as well as by calendar [[7]](#sources), which supports offering one when ratings climb.
6. **Where this RFC goes further than its sources:** the 1% band, two check-ins before a goal is a decision, three highlights, and goals written at the bottom of the rep range are engineering choices, tuned against the simulated lifters.

## Alternatives considered

**Keep Reports and add a weekly summary.** The least change. It loses because the lifter would read two pages a week and a third at the block's end, each with part of the answer.

**Goals as estimated maxes.** Simpler math and one number per lift. It loses because lifters train sets, and the workout already speaks in sets.

**Let the lifter's AI write the check-in.** An AI writes well and can judge. It loses because Topset must work without one and has no AI costs; the AI adds to the page instead.

**Changes only at the block's end (RFC 0028 as written).** Fewer interruptions. It loses because a flat muscle in week 2 would wait four weeks, and each change still goes through review and Undo.

## Tradeoffs and risks

- **Goals that feel like failure.** A goal behind can discourage. The status is plain, a goal behind once is not raised, and the lifter can move a goal at any time.
- **More program churn.** Weekly changes could make a block noisy. At most three highlights, two of which need two weeks of evidence, and every change is a draft the lifter accepts.
- **Revisit** if most goals are moved by the lifter in the first week, which would say the suggestion is off, or if fewer than half of check-ins are opened.
