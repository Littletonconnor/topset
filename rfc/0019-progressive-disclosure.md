# RFC 0019: Progressive disclosure

Status: Accepted (15 Dec 2026).

## Summary

A lifter opens Topset between sets, with a few seconds of attention and often one free thumb. Every sentence on a screen competes with the number that screen exists to show. Topset's screens today carry 69 explanatory footers across 178 list sections, and they mix three different jobs: what happens if you tap this, what a term means, and why a number matters. Only the first needs to be read at the moment of acting. The other two are read once, if ever, and then sit on the screen forever.

This RFC adopts progressive disclosure as an app-wide rule. A screen shows what the lifter needs to decide or act now: the number, its state in words, and the consequence of the control in front of them. Definitions, reasons and research move behind a small info button that opens a native sheet, written once per topic and reused wherever the topic appears. The proposal says when a sheet is the right tool and when another pattern is (part 1), where its button goes (part 2), what the sheet holds (part 3) and how it reads (part 4). Progressive disclosure is a long-standing usability practice that improves learnability, efficiency and error rate [[1]](#sources), and the iOS Human Interface Guidelines recommend it for controls and sheets [[2]](#sources) [[3]](#sources). People rarely read help text before acting [[5]](#sources), so text that is always visible costs everyone and helps few; text one tap away costs nothing until it is wanted.

## Problem

Progressive disclosure defers secondary material to a second level that people open on request. Its benefit depends on getting the split right: everything people frequently need stays on the first level, and the first level stays free of what they rarely need [[1]](#sources). Topset has no rule for that split, so each screen made its own choice, usually to explain in place.

### Explaining in place

A footer is the small grey text under a grouped list section. iOS draws it with the same weight and position whether it says "This can't be undone" or "RPE is how hard a set felt". When most sections carry one, the footer stops working as a signal: the warning that matters reads like the definition that doesn't. People who are focused on a task skip instructional text and learn by doing [[5]](#sources), so a screen full of explanation is mostly unread, and the one line that should be read is lost among the rest.

What changes: footers keep only consequences, errors and values that change with input. Explanations move to info sheets.

### The same explanation in several places

Topset defines RPE in three places with three different wordings (`ProgressionScreen`, `TrainingScreen` and `SlotEditorSheet`), explains plate pairs three times (`YourGymScreen`, `GymScreen`, `UnitsScreen`), and says what an AI can and cannot do in three more (`ConnectAIScreen`, `ConnectionScreen`, `AboutScreen`). Copies drift. One RPE footer says "6 to 10, a whole number", another says "10 means nothing left, 8 means two more reps", a third says "about 2 reps left in the tank". A lifter who reads two of them has to reconcile them.

What changes: each topic has one sheet, written once, opened from every place the topic appears.

### Room only for a sentence

A footer has room for one or two sentences, so the explanation is cut to fit. "The shaded band is where most lifters grow: 10 to 20 hard sets a week" states the claim without what counts as a hard set, where the numbers come from, or what to do when a muscle sits outside the band. The evidence behind the range is mixed in useful ways, with more growth at higher volumes in some trials and no difference in others [[6]](#sources) [[7]](#sources) [[8]](#sources) [[9]](#sources) [[10]](#sources), and a single line cannot carry that honestly.

What changes: a sheet has room for a short answer, what counts, the reason, and its sources, while still being read in under a minute.

## Goals

1. Every footer in the app is a consequence, an error or a live value. Checked by `pnpm check:repo` (`scripts/src/sectionFooters.ts`), which fails on a footer string of more than two sentences or 25 words, the limit [RFC 0020](0020-voice-and-tone.md) sets for supporting text, and by review against the rules below.
2. Each topic is explained in exactly one place. Checked by the `InfoTopic` list: a topic's copy exists once, and a test fails if two topics share a title.
3. An info sheet is read in under 30 seconds. Checked by a test that fails on a sheet body over 120 words, sources excluded.
4. No state is shown by colour alone, and no info button hides something the lifter needs to act. Checked by the accessibility audit in `pnpm ios:sweep`, and by review against the rules below.
5. Every screen with a footer removed still makes sense to a lifter who never opens a sheet. Checked by the screen's no-AI, no-sheet state on the design canvas before it is built.
6. Every More button in the app is the same ⋯ glyph, never a word. Checked by SwiftLint's `more_menu` rule, which fails on any More button not drawn by `MoreMenu`.

## Proposal

The parts are ordered by how much of the problem each removes: the rule for what stays on screen decides everything else, the info button and sheet are how the rest is reached, and the voice keeps sheets from becoming the clutter they replace.

### 1. What stays on screen

A screen keeps, always visible:

- **The number and its state in words.** "9 sets · 1 short", "In range", "Over 20". A state is never shown by colour alone.
- **Consequences of the control in front of the lifter.** "Week 3 only. Next week goes back to the plan." "This can't be undone." A lifter must not need to open a sheet to learn what a tap will do.
- **Errors**, and what to do about them.
- **Promises made at the moment of consent.** On the screen where a lifter connects an AI or turns on Apple Health, the one line that says what the AI can and cannot see stays visible. Elsewhere, the same promise moves to a sheet.
- **Live values** that change with the input above them, such as a count of days or minutes.

Everything else, meaning definitions, how a number is computed, why a range or rule exists, and the research behind it, moves behind an info button. Text that only repeats what the control already says, or tells the lifter to tap a row that already has a chevron, is cut.

Nothing moves two levels deep. A sheet never opens another info sheet; designs that need a third level are usually too complex and lose people [[1]](#sources).

#### Choosing the pattern

An info sheet is one of five ways Topset explains something, and each fits one kind of need. The pattern follows from what the lifter needs the words for:

| The lifter needs                                                  | Pattern                                                              | In Topset                                        |
| ----------------------------------------------------------------- | -------------------------------------------------------------------- | ------------------------------------------------ |
| To act now: a consequence, an error, a live value, a consent line | On screen, as a footer, a row's detail or a `Notice`                 | "Week 3 only. Next week goes back to the plan."  |
| What a term, rule or range means, the same for every lifter       | An info sheet, opened from the ⓘ on the header that names the topic  | RPE, deload, sets per muscle                     |
| Why one computed number is what it is, from their own data        | A popover anchored to that number, holding the lines Topset computed | Why this weight, on a lift's page in the workout |
| A subject with its own data, controls or more than 120 words      | A screen of its own, reached by a row with a chevron                 | An exercise's history; Topset and AI in About    |
| To confirm a loss before it happens                               | An action sheet or an alert                                          | Delete a workout                                 |

Three questions settle a new case, in order:

1. **Would the lifter act wrongly without it?** Then it stays on screen, whatever its length, and is cut until it fits two sentences.
2. **Is it computed from the lifter's own data?** Then it is a value on screen, or a popover reason for one number. An info sheet is static: the same words for every lifter, written by Topset, so it works the same with or without an AI.
3. **Does it explain a term, a rule or a range?** Then it is an info sheet, and if the topic already has one, the new screen opens that one. A topic is never explained in two places, and a screen never writes its own sheet.

Some text earns none of these. Words that repeat the control ("Choose your rest"), tell the lifter to tap a row that has a chevron, or describe the screen itself are cut ([RFC 0020](0020-voice-and-tone.md)).

### 2. The info button

An info button is the SF Symbol `info.circle`, drawn at 17 pt in the secondary text colour (`Palette.ink2`) at the trailing end of a section header or card title, with a 44 × 44 pt tap area [[4]](#sources). SF Symbols is the system icon set, the iOS equivalent of an icon font. Its accessibility label is "About" followed by the topic, for example "About sets per muscle".

- One info button per section, and at most two per screen. The platform guidance on help buttons is one per window, because several make the result of each hard to predict [[4]](#sources); two allows a screen with two unrelated charts.
- The button sits on the header, never on each row. A topic that differs per row, such as one exercise's history, is a row that opens a screen, not an info button.
- No label introduces it. People know what the symbol does [[4]](#sources).
- The header it sits on names the topic, or the section the topic governs ("Ask for RPE" opens RPE). When the topic is the whole screen rather than one section, the button sits at the trailing end of the screen's lead line, as on the Change log, never in the navigation bar, where it competes with the screen's actions.
- Never in the workout dock, on the set keypad, or anywhere a tap logs a set. Mid-workout screens are for logging, and a stray tap there must not cover the set the lifter is about to log.
- Never as the only way to reach an action. A sheet explains; it does not hold the button that fixes the problem.

### 3. The info sheet

An info sheet is a native iOS 26 sheet with the medium detent, the large detent and a visible grabber [[3]](#sources). A detent is a height a sheet rests at; the medium detent shows the most relevant content first and the lifter can drag up for more, which is progressive disclosure inside the sheet itself [[3]](#sources). Swipe down closes it. A close button (`Button(role: .close)`, the system's circled X, new in iOS 26) sits at the top trailing edge, matching the day sheet in History. There is no Done button, because nothing is being confirmed.

From the top, a sheet holds:

1. **Title**: the topic as the screen names it, "Sets per muscle", inline in the navigation bar.
2. **The answer**, one or two short sentences in body text that a lifter could stop reading after: "Give each muscle 6 to 16 hard sets a week. Land inside its shaded band and you're doing enough to grow."
3. **Up to three short sections**, each a small-caps label and at most two sentences: what counts, why, and what to do when you are outside it.
4. **Sources**, when the claim rests on research: one row per source with authors, year and journal, opening the paper in Safari. Footnote size, below everything else.

In SwiftUI the sheet is one `DesignSystem` view, `InfoSheet`, driven by an `InfoTopic` enum. An enum is a closed list of named cases, like a TypeScript string union; each case carries its title, answer, sections and sources. A list section shows the button with `InfoHeader("Ask for RPE", topic: .rpe)` as its header; a header Topset draws itself places `InfoButton(.rpe)` at its trailing end. Either way no screen writes its own sheet. Sheets are static and written by Topset, never by an AI, so they work the same for a lifter who has none. Where a fact a lifter needs to act depends on their setup, such as which plan their AI app needs for scheduled tasks, it stays on screen beside the action and the sheet stays the same for everyone.

### 4. Voice

A sheet uses the voice of the rest of the app: plain words, second person, loads in the lifter's unit, whole-number RPE. It reads like a coach at the rack, not a textbook: direct, specific to lifting, and in the lifter's own terms (sets, reps, RPE, the bar). In addition:

- Lead with the answer. The first sentence must stand alone.
- Show it with the lifter's numbers. "The plan says 3 × 8–10 and you get 10, 9 and 8" teaches double progression faster than a definition of it.
- 120 words at most, sources excluded. A topic that needs more is two topics.
- State what the evidence shows and how strong it is, without hedging every clause. "Studies of trained lifters found…" rather than "some research may suggest…".
- No exclamation marks, no hype, no "simply" or "just".
- Name the lifter's choice, not an order: "Under the band is fine for a lighter block," not "Add sets."

### 5. The topics

From the audit in the Research section, these topics cover the explanations that repeat or that need more than a footer. Each opens from every place below and nowhere else:

| Topic                                  | Opens from                                                                      |
| -------------------------------------- | ------------------------------------------------------------------------------- |
| Sets per muscle                        | Build › Your week, Review changes                                               |
| RPE                                    | Setup's progression step, Settings › Training, the sets-and-reps editor         |
| How weights go up (double progression) | Settings › Training, Build › the basics, Edit program, the sets-and-reps editor |
| Deload                                 | Build › the basics, Edit program                                                |
| Estimated one-rep max                  | History's lifts list, the import preview                                        |
| Plates and rounding                    | Setup's gym step, Settings › a gym's barbell                                    |
| What your AI can do                    | An AI connection's screen                                                       |
| Versions and undo                      | The Change log, a program day's "From now on"                                   |
| How check-ins work                     | Your AI on Home                                                                 |

A new topic is a new `InfoTopic` case, written to part 4 and to the limits its tests check, and added to this table.

The sets-per-muscle card is the first application. Each muscle keeps its own band, the same one the lifter's AI reads in the training summary (chest 10 to 14, hamstrings 6 to 12), shows each muscle's state in words and a status glyph (under, in range, over) in the status colours that never include red, marks the gap to the bottom of a muscle's band with a hatched stretch and the part past its top in solid orange, adds the info button to its header, and drops its footer.

### 6. The More menu

Actions a lifter needs only now and then, such as adding a note, editing Home, swapping a lift or deleting a workout, sit behind one More button rather than on the screen. iOS draws a More button as the SF Symbol `ellipsis` (⋯) with no text, and people read it as "more for this screen" [[11]](#sources) [[12]](#sources) [[13]](#sources). A button that says "More" in words is the same control in a form iOS never uses, and a lifter reads it as something else.

- **One glyph, never the word.** Always `ellipsis`, never `ellipsis.circle` and never a text label. Toolbars draw their own glass container, so a symbol with a circular border is redundant there [[12]](#sources).
- **Two placements.** In a navigation bar or sheet header it is a toolbar item at the trailing edge, left of the close button, icon only on the system's glass. On a card or row title it sits at the trailing end as a 32 pt circle on the control fill, in the secondary text colour, with a 44 × 44 pt tap area [[4]](#sources).
- **One per screen, card or row**, holding everything that is not the main action. Destructive actions go last, in their own section, in red.
- **A long press offers the same actions** on rows and on cards a list repeats, so the ⋯ button is not the only way in there. The main action is never only in the menu [[11]](#sources).
- **Its VoiceOver label is "More"**, or "More for" and the item when a screen holds several, such as "More for Bench Press".

In SwiftUI every More button is one `DesignSystem` view, `MoreMenu`, with a `placement` of `.toolbar` or `.inline`, so the glyph, size and label are written once. SwiftLint's `more_menu` rule fails on a `Menu` or `Button` titled "More" or "Options" and on any other use of the `ellipsis` glyph, so a new screen cannot draw its own.

## Research

### Sources

1. [Nielsen 2006, Progressive Disclosure](https://www.nngroup.com/articles/progressive-disclosure/). Industry report from a usability research firm. Defines the practice, its effect on learnability, efficiency and error rate, and the two-level limit.
2. [Apple, Human Interface Guidelines: Disclosure controls](https://developer.apple.com/design/human-interface-guidelines/disclosure-controls). Official documentation. "Use a disclosure control to hide details until they're relevant."
3. [Apple, Human Interface Guidelines: Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets). Official documentation, updated March 2026 for iOS 26. Medium detent "to allow progressive disclosure of the sheet's content", grabber, swipe to dismiss, one sheet at a time.
4. [Apple, Human Interface Guidelines: Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons). Official documentation. 44 × 44 pt hit region; help buttons one per window, opening help for the current context, with no text introducing them.
5. [Carroll and Rosson 1987, Paradox of the active user](https://www.nngroup.com/articles/paradox-of-the-active-user/), in _Interfacing Thought_, MIT Press. Peer-reviewed book chapter, read through the summary by the publisher of source 1 (secondary). People start tasks without reading instructions and learn by doing.
6. [Schoenfeld, Ogborn and Krieger 2017, Dose-response relationship between weekly resistance training volume and increases in muscle mass](https://doi.org/10.1080/02640414.2016.1210197), _Journal of Sports Sciences_. Peer-reviewed meta-analysis of 15 studies.
7. [Schoenfeld et al. 2019, Resistance training volume enhances muscle hypertrophy but not strength in trained men](https://pmc.ncbi.nlm.nih.gov/articles/PMC6303131), _Medicine and Science in Sports and Exercise_. Peer-reviewed randomised trial, 34 trained men, 8 weeks.
8. [Brigatto et al. 2019, Dose-response relationship of weekly resistance-training volume and frequency on muscular adaptations in trained men](https://pubmed.ncbi.nlm.nih.gov/30160627/), _International Journal of Sports Physiology and Performance_. Peer-reviewed randomised trial, 49 trained men, 6 weeks.
9. [Baz-Valle et al. 2022, A systematic review of the effects of different resistance training volumes on muscle hypertrophy](https://pmc.ncbi.nlm.nih.gov/articles/PMC8884877), _Journal of Human Kinetics_. Peer-reviewed systematic review of 7 studies in trained men.
10. [Pelland et al. 2024, The resistance training dose-response: meta-regressions exploring the effects of weekly volume and frequency on muscle hypertrophy and strength gain](https://sportrxiv.org/index.php/server/preprint/view/460). Preprint (SportRxiv, version 2), 67 studies, 2,058 participants. Not yet peer-reviewed.

11. [Apple, Human Interface Guidelines: Pull-down buttons](https://developer.apple.com/design/human-interface-guidelines/pull-down-buttons). Official documentation. A More pull-down button holds items that do not need a prominent place; people understand it offers more for the current context, though the ellipsis does not predict its contents.
12. [Apple, Human Interface Guidelines: Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars). Official documentation, updated for iOS 26. Add a More menu for less important actions; prefer symbols to text; prefer system symbols without borders, such as an outlined circle, because the toolbar draws the container.
13. [Apple, Human Interface Guidelines: Icons, Standard icons](https://developer.apple.com/design/human-interface-guidelines/icons#Standard-icons). Official documentation. The standard symbol for More is `ellipsis`.

Sources 6 and 7 were read in full; 8, 9 and 10 from their abstracts and summaries. Source 5's original chapter could not be read; the claim rests on the linked summary and on source 1.

### What we learned

1. Progressive disclosure improves three of the five usual measures of usability, learnability, efficiency and error rate, provided the first level holds everything people frequently need [[1]](#sources).
2. More than two levels of disclosure loses people [[1]](#sources). Apple recommends one help button per window and no introductory text for it [[4]](#sources).
3. Apple names the medium sheet detent as a progressive-disclosure tool in its own right: the most relevant content first, the rest by dragging [[3]](#sources).
4. People focused on a task do not read instructions first [[5]](#sources). Explanatory text left on screen is mostly skipped, which also hides the warnings placed beside it.
5. Muscle growth rises with weekly sets per muscle. Across 15 studies, 10 or more sets a week produced about 9.8% growth against 6.6% for 5 to 9 sets and 5.4% for fewer than 5, with each extra set worth about 0.37 percentage points; the three-group comparison was a trend rather than significant [[6]](#sources).
6. The gains shrink as sets rise. A 67-study meta-regression found diminishing returns for both growth and strength, more pronounced for strength [[10]](#sources). A review of trained men proposed 12 to 20 sets as a standard recommendation and found no significant difference between 12–20 and more than 20 for quadriceps and biceps [[9]](#sources).
7. Sources disagree on the top of the range. One trial found more growth at 30 to 45 weekly sets than at 18 to 27, with no difference in strength [[7]](#sources); another found no significant differences between 9, 18 and 27 sets [[8]](#sources). Each muscle's band is therefore where most lifters grow well, not a ceiling, and the sheet says so.
8. Strength needs fewer sets than size: strength gains were similar across volumes in source 7, and flatten earlier in source 10. The sheet tells a lifter training for strength that under 10 can be enough.
9. Topset has 69 section footers in `apps/ios/Packages/TopsetKit/Sources`. Seventeen explain a topic and move to the eight sheets in part 5 of the proposal. Five repeat what the screen already shows ("Tap one to choose its exercises" under rows with chevrons), duplicate another screen word for word, or describe a readiness score the app no longer has; they are cut. The other 47 are consequences, errors, live values or consent lines, and stay, shortened where they run past 25 words.
10. Apple's guidance treats the More button as a disclosure tool too: one ellipsis symbol, no border in toolbars, for actions that do not need a prominent place [[11]](#sources) [[12]](#sources) [[13]](#sources). Topset had six More buttons drawn two ways: three in-card circles, each drawn by hand, and three toolbar menus labelled "More" in words, which the History day sheet header showed as a text capsule.

## Alternatives considered

**Keep footers and shorten them.** Best case: no new component, nothing hidden, every word visible. It fails the repeated-topic problem (three RPE definitions stay three), and a shorter explanation is a less honest one, as the sets-per-muscle footer shows.

**Inline expanding text ("Learn more" that grows the section).** Best case: no modal, the explanation appears next to its subject. A `DisclosureGroup`, the SwiftUI view that expands and collapses a group of rows like an HTML `<details>` element, is the platform's control for hiding detail in place [[2]](#sources). It loses on two counts: an expanded section pushes the content the lifter was reading down the screen, and an expanded explanation in a list cannot hold a sources list without making the list itself long. Disclosure groups stay the right choice for hiding options, such as advanced settings, rather than explanations.

**Popovers or tooltips.** Best case: lightest possible, the text floats beside the icon. On iPhone a popover is presented as a sheet anyway unless forced, a forced popover covers the content it explains, and a tooltip that appears on press has no room for sources and no VoiceOver-friendly way to stay open. They lose for topics. They keep one job, the reason behind a single computed number (part 1), where two or three lines anchored to the number cover less than a sheet would.

**A Help screen in Settings.** Best case: all explanations in one place, nothing on the working screens. People do not leave a task to look things up [[5]](#sources), and help that is not opened from its context is help for a different moment [[4]](#sources).

**Do nothing.** Footers keep accumulating at about one per section, and each new one makes the existing ones harder to notice.

## Tradeoffs and risks

- **Hidden means unseen.** Most lifters will never open most sheets. That is the intent for definitions and research, and the rule in part 1 keeps consequences, errors and consent on screen so nothing needed to act is hidden. If a sheet's content turns out to be needed to act, it moves back on screen.
- **A sheet interrupts.** It covers half the screen. Sheets are never offered mid-workout, and the medium detent keeps the screen under it partly visible.
- **One more component to keep consistent.** `InfoSheet` and `InfoTopic` are one view and one list, and every sheet goes through them, so a style change is made once.
- **Evidence moves.** The volume research is active and a large preprint is not yet peer-reviewed [[10]](#sources). Sheet copy names its sources and years so it can be updated, and a change to a muscle's band is a change to the training math, not to a sheet.
- **Revisit** if review finds footers growing back, if a sheet regularly needs a third level, or if the screen sweep shows lifters cannot complete a task without opening a sheet.
