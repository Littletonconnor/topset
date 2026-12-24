# RFC 0020: Voice and tone

Status: Accepted (13 Dec 2026).

## Summary

Every word Topset shows a lifter is part of the product: a title that says what a screen does saves a tap, and a sentence that explains what the app is not costs attention and builds nothing. Topset's copy is written by many agents across many changes, so without shared rules each screen drifts toward its writer's habits. The most common drift is defining a feature by what Topset lacks ("There's no chatbot in this app") instead of by what the lifter gets.

This RFC sets one voice for every lifter-facing word Topset writes, and the rules that keep it: say what helps the lifter do next, lead with the outcome, stay short enough to read mid-set, and talk to the lifter as "you". Research shows concise, objective text is measurably easier to use, that negative statements take longer to understand, and that reading on a phone halves comprehension, so these rules are about usability, not taste. The patterns a script can see are checked by `pnpm check:repo`; the rest are judgment calls listed in `apps/ios/AGENTS.md`.

## Problem

Text on a phone is read in fragments. A cloze test of the same policy text found 39% comprehension on a desktop screen and 19% on an iPhone-sized one [[1]](#sources). Readers with limited literacy, and anyone under time pressure, reread or skip dense text [[2]](#sources). A lifter between sets is under time pressure. Each extra word on a Topset screen competes with the number the lifter came for.

### Describing a feature by what is missing

A sentence such as "There's no chatbot in this app" answers a question the lifter did not ask, and states a negative that must be inverted before it helps. Negative sentences take longer to verify and are verified less accurately than affirmative ones [[3]](#sources). The same study found the cost shrinks when the negation answers a question already in the reader's mind, which is why a promise such as "It can never change a logged set" works where the lifter is deciding whether to trust an AI. What changes: copy says what the lifter can do or gets; a negative is kept only for a promise about the lifter's data or control, where the question is already being asked.

### Explaining instead of guiding

Rewriting a site to be concise raised measured usability by 58%, scannable by 47%, objective (no promotional language) by 27%, and all three together by 124% [[4]](#sources). Apple's guidance asks every word to earn its place, puts the most important information first, and labels actions with verbs [[5]](#sources). Topset screens that open with background before the action ask the lifter to read before they can act. What changes: titles and buttons say what happens; supporting text gives the outcome first and the reason second, in at most two short sentences.

### Tone that does not fit the moment

Tone changes how trustworthy a product seems: in a controlled comparison, friendlier but still professional wording raised trustworthiness, and trustworthiness explained 52% of the variation in whether people would recommend the company [[6]](#sources). Apple's guidance distinguishes a straightforward tone for serious moments from a lighter one for achievements [[5]](#sources). Hype, interjections and exclamation marks read as insincere in an error and as noise mid-set. What changes: one constant voice, with tone set by the moment (part 3).

### Rules that live only in one writer's head

Topset's app has about 900 user-facing strings across 14 Swift targets. Without written rules, each agent writes in its own default register. What changes: this RFC is the reference, `apps/ios/AGENTS.md` carries the judgment calls, and a check catches the patterns that recur.

## Goals

1. **No copy defines Topset by absence.** No app string says what Topset lacks. Checked by `pnpm check:repo`.
2. **Topset speaks as itself.** No app string uses "we", "our" or "us"; Topset or the thing that acts is named. Checked by `pnpm check:repo`.
3. **No hype.** No exclamation marks, interjections or filler words such as "simply" in app strings. Checked by `pnpm check:repo`.
4. **Short.** Supporting text under a title or in a footer is at most two sentences and about 25 words; longer explanations sit behind an info button. Checked in review.
5. **Works without AI.** Every string reads complete to a lifter with no AI connected. Checked in review and by the no-AI screen states.

## Proposal

The parts are ordered by how often the mistake occurs and how much attention it costs.

### 1. Say what helps, not what is missing

- Describe a feature by what the lifter can do or gets. "Claude drafts a program from your training. You review it here before it starts." Not "There's no chatbot in this app."
- Keep a negative only for a promise about the lifter's data or control, where they are already deciding whether to trust something: "It can never change a logged set."
- Every string reads complete for a lifter who never connects an AI. AI copy adds an option; it never implies the app is lesser without one, and the no-AI action comes first where both are offered.
- Empty states say how to fill them, with the button to do it [[5]](#sources).

### 2. Lead with the outcome, then stop

- Titles say what the screen does or what happened: "Have your AI build it", "Squat is up 15 lb".
- Buttons are verbs naming what happens: "Ask Claude", "Save and start Monday", "Discard workout". Not "OK" or "Let's go" [[5]](#sources).
- Supporting text gives the outcome first and the reason second. At most two sentences, about 25 words, one idea each. Anything longer goes behind an info button.
- Cut words that change nothing: "just", "simply", "already", "in order to".
- Cut sentences that change nothing: how long a step takes, what the screen will do by itself, that the app remembers something, hedges ("often", "usually") and reassurance ("No password, ever", "Keep logging as usual"). If the lifter would act the same without the sentence, it goes.
- A destructive confirmation names the thing and what it loses: "Delete Push day? Its workouts stay in History." Never "Are you sure?"
- An error says what to do next, without blame: "Codes last 10 minutes. Send a new one." [[5]](#sources).

### 3. One voice, tone by moment

The voice is a knowledgeable training partner: calm, plain and exact. It never changes. Where copy explains training (programs, progression, effort, volume), it reads as an expert strength coach would write it: precise terms with a plain gloss on first use, the reason behind each rule in a clause, and figures that match the training math exactly. The tone follows the moment:

- **Mid-workout:** terse. Numbers first, fragments allowed in labels: "315 × 5 @ 8", "Rest, 90 s".
- **Setup and empty states:** welcoming and concrete about the next step.
- **Records and progress:** let the number carry it. "New best: 315 × 5", never "Amazing!". A shared picture tags it "PR", the word people outside the app know, and names the unit and leaves out RPE: "315 lb × 5".
- **Errors and destructive actions:** straightforward and exact about what happens.

### 4. Words

- Talk to the lifter as "you". Name Topset, the AI ("Claude", or "your AI" when several or none are connected) or the thing that acts. Never "we", which leaves the reader guessing who [[5]](#sources).
- Use the lifter's words: workout, set, program, draft, version, best. Name the AI app they use. Technical terms (MCP, e1RM) appear only where the lifter needs them, with a plain gloss on first use.
- "Program" is the one word for a plan and the weeks it runs. Never "block", "check-in" or "report" to a lifter: a finished week is "How week 3 went", the end of a program asks "What's next?", and what an AI wrote about either is its recap.
- Loads in the lifter's unit, pounds or kilograms, written `load × reps @ RPE`, RPE as whole numbers of reps in reserve. A lifter in their first year reads the reps they had left instead, on every screen: `load × reps, 2 left`.
- Sentence case everywhere; `›` for a path in the app: "You › AI connections". "Tap", never "click".
- No exclamation marks, emoji or interjections ("oops").

### 5. Keeping it true

`pnpm check:repo` reads every string literal in the app's Swift sources, outside comments, logs and tests, and fails on the patterns of goals 1 to 3: absence phrasing ("there's no", "no chatbot", "nothing else", "without AI"), "we", "our" and "us", hype and filler words, exclamation marks, "click" and "are you sure", and, since the copy audit of 14 Dec 2026, the habits that read as written by a machine: time estimates ("about a minute"), talk about the app instead of the lifter's next step ("this screen moves on by itself", "Topset remembers your pick"), hedges and reassurance ("often", "usually", "if you like", "as usual", "no password, ever") and vague errors ("something went wrong"). Interpolated code inside a literal is not read as words. Each failure names the line and the fix. Length, order and tone for the moment are judgment calls, written as rules in `apps/ios/AGENTS.md` and checked in review. A judgment mistake corrected twice becomes a pattern in the check.

The voice the lifter's AI uses when it writes to them is set separately, in the MCP server's instructions; it follows the same principles.

## Research

### Sources

1. [Singh, Sumeeth and Miller 2011, Evaluating the readability of privacy policies in mobile environments](https://ideas.repec.org/a/igg/jmhci0/v3y2011i1p55-78.html). Peer-reviewed (IJMHCI). 50 participants; cloze comprehension 39.18% on a desktop screen and 18.93% on an iPhone-sized screen. Figures as reported in [the NN/g summary](https://nngroup.com/articles/mobile-content-is-twice-as-difficult-2011); the paper itself is paywalled and was not read in full.
2. [US Office of Disease Prevention and Health Promotion, What we know about users with limited literacy skills](https://health.gov/healthliteracyonline/what-we-know/full). Official guidance. Eye-tracking and usability studies: readers reread, skip, and struggle with dense text; mobile content is harder for all users.
3. [Wang et al. 2021, Verifying negative sentences](https://link.springer.com/article/10.1007/s10936-021-09798-9). Peer-reviewed (Journal of Psycholinguistic Research). Negative sentences took longer to verify and were verified less accurately (0.88 against 0.96); the cost depends on context.
4. [Morkes and Nielsen 1997, Concise, scannable, and objective](https://www.nngroup.com/articles/concise-scannable-and-objective-how-to-write-for-the-web/). Industry report, 51 users in the measurement study. Usability up 58% concise, 47% scannable, 27% objective, 124% combined.
5. [Apple Human Interface Guidelines, Writing](https://developer.apple.com/design/human-interface-guidelines/writing). Official docs. Fewer words, important information first, verbs on buttons, match tone to context, avoid "we", clear next steps on empty screens, errors without blame.
6. [Nielsen Norman Group 2016, The impact of tone of voice on users' brand perception](https://www.nngroup.com/articles/tone-voice-users/). Industry report, 100 survey participants. Friendlier professional tone raised friendliness by 0.3 to 0.7 and trustworthiness by 0.3 to 0.4 points on a 5-point scale; trustworthiness explained 52% of desirability.

### What we learned

1. Phones halve reading comprehension, and pressured readers skip dense text, so brevity is a usability requirement [1] [2] [4].
2. Negation costs processing time and accuracy, except where it answers a question the reader already has [3].
3. Concise, objective text measurably improves task performance; promotional language hurts it [4].
4. Tone affects trust, but the measured effects are modest, under one point on a five-point scale [6]. This RFC treats tone as a consistency rule, not a lever for engagement.
5. Sources [4] and [6] study websites, not apps used mid-exercise; this RFC assumes the effects are at least as strong on a phone between sets, which [1] and [2] support but do not measure directly.

## Alternatives considered

- **Prose rules only, in `AGENTS.md`.** Cheapest, and judgment calls must be prose anyway. Not chosen alone because the absence and "we" patterns recurred across several changes; a recurring mistake belongs in a check.
- **A full style guide with a word list for every term.** Thorough, and large teams use one. Not chosen because most of it would describe what the code already shows, cost context on every task, and go stale; Topset's vocabulary already lives in the MCP glossary.
- **A length limit enforced by the check.** Objective and easy to run. Not chosen because strings are often built from parts, so a literal's length does not equal what the lifter reads; length stays a review rule.

## Tradeoffs and risks

- **Some judgment stays unchecked.** Length, order and tone are reviewed, not enforced, and will sometimes slip. A slip corrected twice gets a pattern.
- **The check can flag a correct string.** A word such as "us" in a prompt the lifter sends to their AI is in the lifter's voice. Such a string is reworded; if a real case cannot be, the pattern is narrowed in the same change.

Revisit if lifters' feedback shows screens are too terse to understand, or if the check's patterns start flagging correct copy more than once a month.
