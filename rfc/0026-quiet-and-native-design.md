# RFC 0026: Quiet and native design

Status: Accepted (16 December 2026).

## Summary

A lifter glances at Topset between sets, tired, often at arm's length. The screen has to say one thing first, and it has to feel like part of the iPhone, so nothing in it needs learning. The app falls short of both today: every title is set in the heaviest weight, labels are in capitals, 109 hand-drawn icons replace the system's, and numbers sit in tiles inside cards. When everything is loud, nothing leads.

This RFC makes three rules that lint enforces, in order of how much of the screen they touch. Type is quiet: titles are bold, labels are semibold or regular in sentence case, and heavy is kept for the one big number a screen is about. Interface icons are SF Symbols, Apple's icon set that is drawn to match the system font; Topset's own pictures each show the lifter's data: the lifter doing the exercise, the bar or other weight they load, and the land they cover. A group of content has one surface: a list row or one card, never a tile inside a card. It also sets one palette that follows the phone's light or dark setting, native sizes and shapes, and info buttons on three ideas only.

## Problem

Hierarchy is how a reader knows what to look at first. Apple's guidelines build it from size, weight and colour, and ask that the relative hierarchy holds as text sizes change [[1]](#sources). Measures of visual clutter predict how hard it is to find a target in a display: the more competing features of similar strength, the slower the search [[4]](#sources). Each practice below adds competing features of equal strength.

### Heavy titles and capital labels

The system's text styles are regular, with bold as the emphasised weight of a large title and semibold for headlines [[1]](#sources). Topset set its large title, title 1 and title 2 in Heavy, overrode the navigation bar's large title to Heavy, set its numbers Heavy, and wrote small bold labels in capitals in 13 places. A screen with a heavy title, heavy numbers and bold capitals has three loudest things. The change: titles use the system's bold, labels are semibold or regular in sentence case, and heavy belongs to the number styles alone.

### Custom icons in system places

SF Symbols come in nine weights that match the weights of the San Francisco font, align with text at every size, and carry the system's rendering modes and animations [[2]](#sources). A tab bar fills the selected tab's symbol itself [[2]](#sources). Topset drew 109 icons of its own with one stroke weight, named after the symbols they replaced, and used SF Symbols in only two places. Its icons sat beside system text and next to the system's own back, share and menu symbols, which they could not match in weight or shape. The change: every interface icon is an SF Symbol, named with `systemImage:` or `Image(systemName:)`; the exercise drawings remain Topset's own.

### Tiles inside cards

Cards suit collections of different kinds of item. For similar items they take more space and are harder to scan than a list [[3]](#sources). Topset has 29 card and tile types. The figures on the workout summary, a finished program, a report and the export screen each drew their own rounded tile, often inside a card or a list row, so one group of numbers had two layers of surface. The change: a figure has no surface; the row of figures sits in one card or one list row.

## Goals

1. No title, label or row in a screen target uses the heavy or black weight. SwiftLint's `quiet_type` rule fails on one.
2. No text in the app is set in capitals by code. SwiftLint's `sentence_case` rule fails on `.textCase(.uppercase)` and on `Text` built from `.uppercased()`.
3. Every interface icon is an SF Symbol. SwiftLint's `sf_symbols` rule fails on a `glyph:` argument or a bundle image in a screen or widget, and `pnpm check:repo` fails on any `.symbolset` file in the repository.
4. A card or list row is the only surface around a group. SwiftLint's `cards_from_design_system` rule fails on a hand-drawn surface of any surface colour in a feature target.
5. A new install shows the phone's own appearance, checked by the `Preferences` default test, and no fixed font size in the app is below 11 points, checked by SwiftLint's `min_text_size` rule.
6. At most three topics carry an info button, checked by the `InfoTopic` list.

## Proposal

### 1. Quiet type

Titles use the system's bold: `topsetLargeTitle`, `topsetTitle1` and `topsetTitle2` are bold, `topsetTitle3` semibold, `topsetHeadline` the system headline. Labels (`topsetLabel`, `topsetMicro`, `SectionLabel`, `Badge`) are semibold in sentence case, with no letter spacing. The navigation bar keeps the system's large title.

Numbers stay the identity, so they keep the number styles: tabular digits and tight tracking. Only the two styles that hold the one big number of a surface stay heavy: `xl`, the value being typed, and `hero`, the Live Activity's countdown. The rest timer is bold, the set rows bold and small figures semibold. This part comes first because type is on every screen.

The strongest evidence for capitals is a study of reading at small sizes, where text in capitals was legible at sizes about 0.1 log units smaller than lower case, for normal and low-vision readers alike [[5]](#sources). The same study found the advantage gone at about ten times the smallest legible size. Topset's labels are caption sizes that scale with Dynamic Type, Apple's setting for text size, well above that threshold, and the cost here is hierarchy, not legibility: capitals add a third loud voice to a screen. Where space is short, a label gets shorter, not capitalised.

### 2. SF Symbols for every interface icon

Screens name a symbol the way SwiftUI does: `Label(_:systemImage:)`, `Button(_:systemImage:)`, `Menu(_:systemImage:)`, `ContentUnavailableView(_:systemImage:)` and `Image(systemName:)`. Topset's own components take the same `systemImage:` label. The tab bar names outline symbols and fills the selected one itself. The custom symbol set and its wrapper are gone.

The exercise drawings are not interface icons. They show the movement and the muscles it trains, which no system symbol does, and they stay in `ExerciseIcons.xcassets` as image sets. Three kinds of picture are allowed for the same reason, and each has one job. The lifter, an exercise drawing standing in a landscape lit by the hour, is what you will do. The weight (a bar with its plates, a dumbbell, a kettlebell, a stack with its pin) is how heavy, or how much is done: a plate or a kettlebell for each workout, on a friend's bar, a rack or a block's stacks, one stack a week, and a loading pin for each workout or month of a lift. The land (the trail friends share) is distance.

A picture earns its place by changing with the data: a decoration that looks the same every day is not one. It says the first thing on its screen, so there is one to a screen, large, at the top of its card. Today's shelves are the exception, Waiting on you, Get set up and the challenges under Friends: the lifter swipes through one card at a time, and each picture shows what its card does, or the lift, the friend or the day it is about. The leaderboard above the challenges is the one gold card, the same at every hour, so the ranking never looks like one more challenge. Cardio's pages open on a rack with a shoe, a boot or a wheel for each workout lately, gold where it set a new best, and put their charts together in one plain card under it; a finished run is a flag for each mile. It carries its own colours, the same in light and dark mode, because a 45 lb plate is blue in any light; that blue is the plate's, not a sign that it can be tapped. Words say everything a picture does, so VoiceOver skips it, and it folds away while the lifter types and at the largest text sizes. Numbers on it are true: a plate the gym doesn't own is never drawn, and where a machine's stack can't be known only the lifter's own number is printed. This part comes second because it touches every row, button and menu, after type.

The pages a lifter comes back to open on a sky as wide as the screen: Today, Friends and a friend's page, History, Calendar, a past workout, a month's or a year's recap, the first month, Workout complete, a program and its days, how the week went and the one thing to fix, Your goals and You. So does the Ask your AI sheet, over the workout, lift or program it is about. The sky is that page's own data and not a scene over it: a plate on each day trained, a kettlebell for each workout, a pin filling toward each goal, the bar a new best bent, a pin a week with a plate for each workout, a plate a lift stamped with what went on it, a boot under each day of the month walked, or the day's lifts side by side with a plate for every set. It holds one big line and one more under it, the ground holds what comes next, and everything else is one page of rows below (`SkyPage`, `SkyHeader`). A blue mark is a workout, a gold one a new best or a gain, and on Friends each person has a colour. A picture that needs a line under it to explain it is drawn again: the day, the name or the number goes on the thing itself. How the week went is three such skies to tap through, and says one thing on each.

Most other screens and sheets open with a smaller one. A page about a lift, a day or a program shows that lift, or the program's first; a page about neither, such as Notifications or Health and wearables, shows a lifter who suits it, in the light of the hour, with the page's first fact over the sky (`SceneCard`). A sheet that opens half way or with the keyboard up gets the short strip. A page whose choices are already pictures (goals, gym equipment, appearance) adds none. Nor does one where the words over the sky would only repeat the title or the first row under them: Sounds, Export, Your data, All programs, Weights, rest and effort, the change log and the undo sheet go straight to what can be done. The rest timer adds none either: its countdown ring is what the lifter looks at, and the next set and its plates stay on the page behind it. A lift's page is the one page whose picture is also its chart: a loading pin stands for each workout, or each month over a longer time, as tall as the weight, with what was added in gold, and the lifter stands beside them. One switch under it picks how far back it goes, there and on the rack of plates over every workout, and the picture keeps its height so the switch never moves. It stays at the largest text sizes, where only its dates go, because the pins are the page's answer and not beside it.

### 3. One surface per group

`Card` (plain or hero), `EmptyCard`, `ProposalCard`, `Notice`, `.cardSurface()` and the system's grouped list row are the surfaces. Content inside them gets no surface of its own: `StatFigure`, which replaces `StatTile`, is a label and a number with no tile, and a row of them sits in one card or one list row. `EmptyCard` shows its symbol in secondary ink with no tinted tile. The live workout's lift strip keeps its tiles, because each tile is a button with a drawing on it, not a group of content.

### 4. One palette that follows the phone

Colour says what can be tapped (blue), what is a record (gold) and the state of a status (green, orange). Backgrounds and grouped surfaces follow the system's grouped background colours, with one raised surface above the background in both themes, never a darker one. One set of status colours serves the app; lines are drawn in one colour, without gradients. Blue is the app's one tint, so buttons, switches and links share it; it stays a touch deeper than the system blue, because the system blue under white text falls short of the 4.5:1 contrast that body text needs. The app follows the phone's light or dark setting until the lifter picks one in Appearance, so light mode is designed as carefully as dark.

Every word reads at 4.5:1 or better on whatever is behind it, in light mode, in dark mode and at each hour of a picture; a symbol or a line that carries meaning reads at 3:1. On cards that is a promise of the tokens: ink, secondary ink, the status colours and a plate's lettering each pass on the background and on a card. A picture is harder, because it keeps its own colours whatever the phone is set to, so it has three rules:

- **On the sky and the far mountains**, words and controls take `.onSky(light)`. It gives words the ink of that hour, dark by day and white at dusk and at night, and it draws a switch, a menu or a button for that sky rather than for the phone's light or dark mode. Every band of every sky and both sides of the far mountains pass with that ink.
- **On the ground** words are white. The near hills and the meadow change from pale to dark within a few points, so neither ink is safe there: words end above them, and a label that belongs there takes `.onGround(light)`, a small piece of the ground behind it.
- **On the plate in the sky** nothing is written, unless the picture uses the dimmed plate and sky made for labels (`wordPlate`, `wordSky`), as the lift page and the labelled stacks do.

A picture grows with its words, so a long title or larger text never pushes a line down into the hills. Tests in DesignSystem hold each colour to the ratio, and SwiftLint's `words_on_sky` fails on the ink without the modifier.

### 5. Native sizes and shapes

- Text never goes below 11 points, Apple's iOS minimum [[1]](#sources), and every screen is checked at the largest accessibility text size. SwiftLint's `min_text_size` rule fails on a fixed size under 11.
- The 56 and 64 point tap targets belong to the live workout, its dock and the Live Activity: the live workout sets a `gymSized` environment value (a value SwiftUI passes down the view tree, like React context) at its root, and buttons read it. Everywhere else a full-width button is 50 points tall, as iOS's own are, and list rows use the standard 44.
- Glass is for controls that float over content: the tab bar, toolbars, docks and toasts. Content and sheets are solid.
- Buttons are capsules, as iOS 26 draws them. Cards, sheets and keys use four radii (12, 16, 24 and the dock's 38) that grow with their size, so nested shapes stay concentric.

### 6. Few explanations, clear labels

A header says enough in its own words. Info buttons stay on the three ideas a new lifter cannot guess from a label, because small circles repeated across a screen become a pattern the eye learns to skip. [RFC 0019](0019-progressive-disclosure.md), part 5, names the three and says what their sheets hold.

## Research

### Sources

1. [Apple, Human Interface Guidelines: Typography](https://developer.apple.com/design/human-interface-guidelines/typography). Official docs. Hierarchy from weight, size and colour; text style weights (large title regular, emphasised bold; headline semibold); 11 point minimum on iOS; Dynamic Type.
2. [Apple, Human Interface Guidelines: SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols). Official docs. Nine weights matching the system font, alignment with text, scales, fill variant chosen by the tab bar, animations, custom symbols only where the set has no fit.
3. [Laubheimer 2016, Cards: UI-Component Definition](https://www.nngroup.com/articles/cards-component/). Industry report. Cards suit heterogeneous collections; for similar items lists scan faster and take less space.
4. [Rosenholtz, Li and Nakano 2007, Measuring visual clutter](https://persci.mit.edu/?p=459). Peer-reviewed, Journal of Vision 7(2):17. Clutter measures that predict search difficulty in displays.
5. [Arditi and Cho 2007, Letter case and text legibility in normal and low vision](https://pmc.ncbi.nlm.nih.gov/articles/PMC2016788). Peer-reviewed, Vision Research 47(19). Capitals more legible near the smallest readable size; no advantage at about ten times that size. Small samples: 3 normally sighted and 4 low-vision readers in the reading-speed experiment.

The Rosenholtz paper was read through its publisher page and abstract, not in full.

### What we learned

1. Apple's type and symbols are one system: the symbol weights are the font weights, and the text styles carry the hierarchy and scale with the reader's setting [1] [2]. The guidance applies to iOS 26 and SF Symbols 7, which Topset targets.
2. Displays with more competing features of similar strength are harder to search [4]. One heavy element, sentence case and one surface per group each remove competing features. This RFC applies that finding to type and surfaces; the paper measures displays in general, not apps.
3. Lists beat cards for similar items [3], which is why figures and rows share one surface instead of a tile each.
4. Capitals are more legible only near the smallest readable size [5]. Topset's labels scale with Dynamic Type and stay above it, so the finding does not hold here; this is where the sources point two ways.

## Alternatives considered

- **Do nothing.** The app keeps a loud, distinctive look that is already built. It loses because the look competes with the number a lifter came to read, and the custom icons never match the system around them.
- **Keep the custom icon set and redraw it to match SF weights.** It would keep a distinct look. It loses because the set would need nine weights and three scales per icon to match the font, the system's own symbols still appear beside it, and it carries none of the symbol animations.
- **Keep capitals for small labels only.** Capitals read well at small sizes [[5]](#sources). It loses because the labels are already above that size and scale up, and a quieter label keeps the hierarchy for the number beside it.
- **Allow tiles for figures on the background.** A tile reads as a button and repeats the card's job. A single card around the row gives the same grouping with one surface.

## Tradeoffs and risks

- Bold titles read as less distinctive than heavy ones. The number styles and the exercise drawings carry Topset's identity instead.
- A screen's look changes in many places at once, so every component baseline image is reviewed again.
- An idea with no SF Symbol (a barbell plate, a superset link) gets a nearby symbol, not a drawing. If a screen needs a symbol the set lacks and no nearby one reads clearly, this decision is revisited for that symbol alone, as a custom symbol drawn from Apple's template.
