# RFC 0030: Friends

Status: Accepted (2026-12-19).

## Summary

Lifters train more consistently when people they know can see how they are doing. In a randomized trial of 790 adults, comparing activity with peers raised exercise class attendance by about 62%. Support from a team, without comparison, did not raise it [[1]](#sources). Topset's training stays private today. It has nowhere to put that effect to work without turning into a social feed, which the app rules out.

This RFC adds **Friends**, a section on Today and the screen behind it, where a lifter sees the people they added. It shows how often each friend trained against their own plan this week, a named level on each shared main lift, and friends' finished workouts, each of which can be cheered. Friends can start four kinds of **challenge**: a week, a lift duel, a weekly league and a goal reached together. A lifter with no friends sees none of it beyond a Share button, a row in You and one invite card on Today that closes for good. A lifter can share a moment as a card that opens Topset at "Add Sam as a friend?". Every comparison is made against each person's own plan or their own strength for their size, never raw weight, so a beginner and an advanced lifter can play the same game. Friends' data never reaches any AI. This is the first time one lifter's data reaches another, so privacy rules lead the design.

## Problem

Training alone leaves out the most reliable lever behavioural research has found for exercise, which is comparison with peers [[1]](#sources). Popular fitness apps add that lever through a public feed of posts, likes and comments. A feed brings content moderation, strangers and the urge to perform for an audience. Each of those works against a quiet, private training log, and Apple requires a way to filter, report and block wherever users can see each other's content [[2]](#sources).

### Raw weight comparisons are unfair

Ranking friends by the heaviest weight lifted rewards body size and sex rather than effort. A 60 kg lifter's 100 kg squat is a better performance than a 110 kg lifter's 140 kg squat. Powerlifting adjusts for this with formulas such as DOTS, a polynomial in body weight with separate female and male coefficients that puts every lifter on one scale [[3]](#sources). For older lifters, masters age multipliers such as the McCulloch numbers raise a 55-year-old's total by about 22% [[4]](#sources). A comparison that ignores body weight, sex and age teaches most lifters that they will never win.

### Streaks and totals reward doing more, not doing the plan

Day streaks and total-volume boards push people to train past their program. Training past the plan is the usual cause of stalls and lost recovery. Topset already scores a week against the lifter's own plan (RFC 0027). A friend comparison should use that same measure, so a lifter who trains three planned days scores as well as one who trains five.

### Sharing has nowhere to land

A lifter who sets a new best can screenshot a screen, but the image carries no way back into the app. Messages turns a link into a large preview card that the recipient can tap [[5]](#sources). A share that is that link gives every shared best a direct path to adding the sender as a friend.

## Goals

1. Nobody sees another lifter's data unless both have added each other through a link or code. Checked by API tests: friend reads return 403 for non-friends and for blocked lifters, in both directions.
2. A friend sees only what the sharer's switches allow. Weights are off by default, and body weight, sex and age are never shown. League members who are not friends see a first name, an initial and points, nothing more. Checked by API tests over every friend read with each switch off.
3. A lifter with no friends sees no tab, badge or repeated prompt that exists only for friends: one invite card on Today, which closes for good. Checked by the no-friends screen tests.
4. Levels and challenge scores each come from one shared fixture that TypeScript and Swift both run (`lift-levels.json`, `challenge-scores.json`). A lifter with no sex, birth year or body weight gets no level, and nothing is guessed. Checked by the fixtures.
5. A 3-day plan done in full scores the same as a 5-day plan done in full, and no score can be raised by typing a lower RPE or logging extra days. Checked by `challenge-scores.json`.
6. No friend data is reachable through MCP. Checked by a `check:repo` rule: no MCP tool imports the friends services.
7. Every friend screen works without an AI connection, since none needs one. Checked by the no-AI screen tests.

## Proposal

### 1. Consent first: mutual links, switches, block and report

Friendship is always mutual. A lifter has one friend link, `mcp.gettopset.app/f/<code>`, also shown as a QR code. A person who opens it sees "Add Sam as a friend?", and one tap adds both. Topset does not read contacts, search people by name or suggest strangers, so a lifter can be reached only through a link they chose to send. Replacing the link makes old copies stop working. A lifter can have at most 100 friends.

What friends see is set by four switches in You › Friends, each one covering all friends at once: days trained (on), new bests and workouts (on), strength for size (on) and weights (off). With weights off, workouts show lift names and new bests without loads, and strength shows levels and percent gained. A fifth switch, Profile photo, shows the lifter's photo beside their name in place of an initial. The server holds a photo only while its owner shows it: turning the switch off or removing the photo deletes that copy. It is on for a photo picked once the picker says friends see it, and off for one picked before that. Only friends get the photo, so someone in the same challenge who is not a friend, or a person opening the link, sees an initial. Body weight, sex and birth year are used to work out levels and are never sent to anyone. Joining a challenge shows its members what that challenge scores, even where a switch is off. The start sheet says so, and joining counts as consent for that challenge only.

A friend's ⋯ menu holds Challenge, Mute, Remove friend, Block and Report. Remove and block end every challenge the two share, with no result. Block also stops future links between the two people and is never announced. Report records the reason for the developer, handled like lifter feedback, and also blocks. Display names are the only text one lifter writes that another reads, and a profile photo is the only picture; Report has a reason for each. Report and block meet the filtering, reporting and blocking that App Review guideline 1.2 asks for [[2]](#sources). Deleting an account removes the lifter from every friend list and challenge, and past results show "A former friend".

Friend data is read only through the app's HTTP API with the lifter's session. MCP tools never import the friends services. A lifter's AI sees only that lifter's own training.

This part comes first because every other part depends on it, and a mistake here cannot be taken back once data has been seen.

### 2. Out of the way until a friend arrives

Most lifters may never add anyone, and a feature they never use should cost them nothing. Friends has no tab: the tab bar is always Today, Programs, History and You. A Friends tab that appeared with the first friend added a fifth destination that most of the app never needed, and it read as clutter.

Friends lives on Today, between Highlights and Pinned. Before the first friend, Today shows one invite card ("Train with friends", Invite a friend) from the lifter's second finished workout, never on day one. Its ✕ hides it for good; adding friends stays in You › Friends. From the first friendship, from either side, the card becomes one Friends card, which can't be hidden the way a pinned chart can.

**The bar.** Everyone's planned workouts this week are one barbell. Each one finished is a plate in that person's colour, the newest facing out with their name, with a gold band for a new best. Bare steel is what is left, the clip goes on when every workout is done, and the bar is empty again each Monday. It counts days lifted, never more than a person planned, so nobody fills it by overtraining and a 3-day lifter's plate is worth a 5-day lifter's. Support from a group did not raise attendance in the trial above and comparison did, so the plates carry names and colours: the bar is shared, and whose plate is missing is plain.

**The trail.** Walks and runs count the same, and each person's face is as far along one path as they have gone since Monday. The path runs to the horizon and has no destination. Its light follows the time of day. Tapping it opens the trail full screen, with the lifter's distance, who is next ahead and next behind, and Start; someone who was behind on the last look and is ahead now is named first, because that is the one change worth going out for. A finished run or walk shows the lifter's face moving up the trail and the two gaps it changed.

When every planned workout is done, the bar opens a page of its own until Monday: the full bar with its clip on, workouts, distance and new bests, who put the last plate on, who went furthest, and Share. A workout's summary shows the bar with the lifter's plate sliding on.

A group that only lifts sees no trail, and one that only walks sees no bar. The person who trained last has a line under the pictures with Cheer beside it; cheers on the lifter's own workout come before it. A friend asking to race, or a race result they haven't opened, comes above the card. A plate and a walk show from the phone's own data the moment they are saved, before the server has them. Someone who hides their days trained is on neither picture. The server sends the week as `week` in GET /v1/friends, with its Monday, so a copy kept over the weekend starts Monday empty. (Changed 2026-12-23: Connor found the two quiet rows of 2026-12-21 hidden and hard to follow, and chose the bar and the trail together.)

Tapping the pictures pushes the Friends screen (the same two, larger, one row for each friend with Cheer, races, strength, latest workouts, past races, recaps) onto Today's stack. A friend's row opens that workout: who, the best set of the day, and Cheer. When the last friendship ends, the section goes and the invite card returns unless it was closed.

Before a first friend there are three other ways in, all on screens that already exist. One is Share on the workout summary and on a new best. Another is the You › Friends row holding the link, the QR code and the switches. The third is a link someone sent. The parts that need no friends reach everyone on screens they already use: a Level row on each lift page with the weight for the next level, a level-up moment on the workout summary, and the month recap. Beyond the one invite card there is no badge and no repeated prompt.

### 3. Compare each person with themselves

**This week**: each friend's days trained over days planned, as dots, in the same form as Home's week strip. The list is ordered by share of plan, with no rank numbers. A friend who has not trained yet reads "Not started this week". Any running challenges sit above the list, one row each.

**Strength**: for each lift that has standards (part 4), the friends who log that exact lift. Each row shows a level and the percent their estimated max rose over the last 12 weeks. Rows are ordered by level, with no rank numbers. Ranks appear only inside a challenge someone chose to join.

**Latest**: friends' finished workouts, newest first. Each shows its lifts and new bests, and top sets if that friend shares weights. When two friends log workouts that overlap by 30 minutes or more, both cards read "Trained with Alex". A friend's page shows the same cards, both levels on each shared lift, and the two lifters' record in challenges ("You lead Alex 3–2").

### 4. Lift levels

A lift gets one of five levels, Beginner, Novice, Intermediate, Advanced or Elite, only where published standards exist. That is the barbell back squat, bench press and deadlift [[6]](#sources)[[7]](#sources). The lifts that Topset's calibration already relates to those three with measured ratios (front squat, incline and dumbbell bench press, overhead press, barbell row, Romanian deadlift) inherit them through those ratios. Every other lift shows its gain only, and no Level row is drawn.

The base thresholds are the published male standards at 180 lb body weight, as multiples of body weight. They are bent along the DOTS body-weight curve [[3]](#sources) so that a 60 kg and a 120 kg lifter are each judged against lifters their size. Female thresholds come from the same curve with DOTS's female coefficients, which reproduce the published female squat standards within 4% at Advanced and Elite [[7]](#sources). The masters multiplier applies from age 40 [[4]](#sources). As a formula:

```
threshold_kg(level, lift, sex, bw, age) = base_multiple(level, lift) × 81.6 × D_sex(bw) ÷ D_male(81.6) ÷ age_multiplier(age)
```

`D` is the DOTS polynomial, with body weight clamped to 40–210 kg for men's standards and 40–150 kg for women's. The lifter chooses "Standards to compare against: Women's, Men's or neither". The default comes from the profile's sex, which Apple Health fills in with permission, and "neither" shows "No level yet" with the gain. Body weight is the 7-day average from Body. When the last weigh-in is older than 30 days, the level keeps its last value and the lift page asks for a weigh-in.

The estimated max that earns a level is the best from working sets of 10 reps or fewer at RPE 8 or harder in the last 6 months. A level goes up once the estimate passes the line by 1%. It goes down only when the estimate is 3% under the line at a weekly check, so day-to-day body-weight swings never flip it. Only a set earns the level-up moment. A level that moves because body weight changed updates quietly. "Advanced at 335 lb, 35 lb to go" is the threshold rounded to the lifter's gym and shown through the load formatter.

### 5. Cheers

Cheer is one tap on a friend's workout, or a double tap on the card. A cheer records who cheered which workout, and each workout card shows the faces of the friends who cheered it. Cheers have no text. After a cheer, a Messages button opens a conversation with that friend for anything more, so Topset hosts no comments.

A cheer waits for the friend's next workout. It is a banner over the first set ("Sam and Jo cheered") that leaves once the set is logged. A walk or a run shows no cheer on the way and uses none up, so one sent before a walk still greets the workout after it. (It was a flag at the first mile until Connor found it confusing, 2026-12-23.) The row just cheered says so. Once the friend has trained, Today tells the one who cheered: "Riley trained with your cheer". Both are worked out on the phone from the workouts and cheers it already has, so nothing is sent or stored for them. (Added 2026-12-23: Connor found it unclear what a cheer does.)

Cheers on the reader's own workout from the last two days come back to them: Home's Friends row reads "Alex and Sam cheered Push day" with their faces, and the top of the Friends screen lists who cheered, each with Cheer back on that friend's newest workout.

### 6. Races and challenges

**Races replace every kind of challenge in the app.** Added 2026-12-23. Connor found eight kinds of challenge confusing and asked for something simple enough to need no explaining. A race is between the lifter and one friend, and there are two:

- **Workouts**: two bars, each as long as that person's own plan. The fullest on Sunday wins, and two full bars tie. It is the week below, shown as days of a plan instead of points.
- **Walks and runs**: two faces on one trail. The furthest on Sunday wins, and a mile walked counts the same as a mile run. It is the miles duel of part 10 without "Even it out".

Starting one is a single sheet: tap a face, tap what to race on, send. Each picture shows where the two stand this week, because a race over this week counts everything since Monday; next week is the other choice. The invite sits above the friends card on Today with "I'm in" and "Not now". A race has a row on Friends that says where the lifter stands and a page with the two bars or the trail. Its result page says who won, by how much and how many times they have now, and starts the same race again in one tap. "Call it off" ends a race for both with no result.

One-lift races, leagues, goals for a group and running clubs can no longer be started from the app. The server keeps them, so an older version of the app still works, and one that is still running shows as a plain row with its name, the days left and Leave until it ends. Their results stay in Past races, and their trophies in the case. The rest of this part, and clubs in part 10, describe what the server keeps.

One Challenge button on a friend's page opens four kinds. Two people can run at most one of each kind at a time. Each challenge can start now, with each plan cut to the days that remain, or on Monday.

**Plan points.** The week and the league share one point table. Plan points are `300 × days trained ÷ days planned`, rounded, so 3 of 3 scores 300 and 4 of 5 scores 240. Days past the plan add nothing. Each person's planned days are frozen at the start of their own Monday, or at the challenge's start, so cutting a program midweek or skipping a day changes nothing. A deload day counts as a planned day. A lifter with no program answers "How many days this week?" once, from 1 to 7, and an Any days program uses its N a week.

**No best points.** New bests score nothing in a week or a league. A best only comes from a hard set, so scoring it rewarded logging a lower RPE than was true, and a deload week taken on schedule cost points. New bests stay in the workout's gold moment, the share card and the month recap.

- **A week** (two people, to Sunday): plan points. A tie reads "Tied", and both get the card.
- **Week together** (two people, to Sunday): each keeps their own plan, and nobody wins alone. The week is kept only when both trained every planned day; then both earn Kept together beside Plan kept, and otherwise neither does. It never moves the head-to-head record, and a rematch earns nothing extra. The board shows the days left between the two and whose week it is waiting on.
- **A lift duel** (two people, 4 or 8 weeks): one lift both have logged at least 3 times in the last 8 weeks, on which both have finished calibrating. Assisted and bodyweight lifts are not offered. Each start is that person's best estimated max in the last 12 weeks. Gain counts only above it, and only from sets at RPE 8 or harder, where an RPE that is one off moves the estimate about 3%. Gains are judged against the usual monthly gain for each person's level at the start, so "3.1%, twice your usual pace" can beat a beginner's raw 6%. Pace is `gain ÷ (usual monthly gain × weeks ÷ 4.35)`, to a tenth, and the higher pace wins; equal paces tie. Friends see percent and pace, never loads.

  | Level at the start                             | Usual gain a month |
  | ---------------------------------------------- | ------------------ |
  | Beginner                                       | 2.5%               |
  | Novice                                         | 1.25%              |
  | Intermediate                                   | 1.0%               |
  | Advanced                                       | 0.6%               |
  | Elite                                          | 0.25%              |
  | No level, lift first logged under 6 months ago | 1.25%              |
  | No level, lift logged for 6 months or more     | 1.0%               |

  Intermediate is anchored on competitive powerlifters, whose totals rose about 10.7% a year for men and faster for women [[8]](#sources). The other rows keep the ratios between training levels in the strength gains reported for untrained, moderately trained, trained, advanced and elite lifters (40%, 20%, 16%, 10% and 2%) [[9]](#sources), scaled so trained reads 1.0%. Elite's ratio gives 0.125%, which would count one percent eight times over, so Elite is held at 0.25%.

- **A weekly league** (3 to 12 people, weekly for a 12-week season): plan points each week. A lifter is in at most 3 leagues. Members who are not friends with each other see first name, initial and points only, with an Add friend button. Someone who leaves keeps their points, marked "Left", until Sunday. The season card shows each member's best weeks, so a lifter who trains every week can win the season without winning a week.
- **A goal together** (2 to 12 people, one month): the sum of everyone's planned days trained against the sum of their planned days, fixed on the 1st. There is no winner. Someone who leaves takes their untrained planned days off the goal.

Each person's week runs Monday to Sunday in their own time zone. A result becomes final 12 hours after the last member's Sunday ends. A workout counts on the day it started, and a workout synced late counts if it arrives before the result is final. Edits after that change History but not the result. Any member can pause a challenge once, for illness or injury, which ends it with no result and offers a rematch. Scores are computed by the server on read, from synced workouts and each member's frozen plan. Only members, dates and frozen plans are stored.

**What each board shows.** A running challenge's screen is drawn for its kind, from the same read. A week shows each person's Monday to Sunday as seven days, trained or not, with today marked. A lift duel draws each person's gain week by week, in percent, against a dashed line for the reader's usual pace over the duel. A league shows this week's places, last week's top three, and the season table ranked the way the champion is, by season points and then weeks won. A goal shows who in the group trained today, which opens their workouts to cheer. The server sends days trained in the current week (or the goal's month), a duel's gain at the end of each week so far with the usual pace, each league member's weeks won and season points, and last week's top three, people who tie sharing a place.

**When one ends.** At its final time the server stores the result once: each member's score, and who won, lost or tied. A stored result never changes, so a workout edited later changes History and not the result, and the past list and trophies read stored rows only. A week or a league week is final 12 hours after the last member's Sunday ends, a duel 12 hours after its last day, and a goal 12 hours after the month's last day. The phone says a result is in once, at the top of Friends and Challenges and on Home's Challenges row, and its page ends the way its kind plays: a week side by side, a race or league showing third, second and first before the rest, a duel's paces growing as bars, and a goal filling one bar for everyone. A season's page adds each member's weeks, the 10 that counted solid, and three awards worked out on the phone from the season's weeks: Most improved (the second half's mean points over the first's), Every planned week and Most weeks won. Ties share an award. A rematch is the same kind with the same people and lift, starting Monday.

**Past challenges.** The Friends screen ends with Past challenges, newest first by month, each row naming the kind, the people and the outcome. A friend's page shows the record between the two lifters: wins and losses in weeks and duels between them, with ties counted apart ("You lead Alex 4–3, 1 tied"). Leagues and goals are not head to head, so they stay out of the record. A paused challenge has no result and counts nowhere. After a friend is removed or blocked, past rows keep the result and read "A former friend".

**Trophies.** A result can add a trophy to the lifter's case, shown on their page to every friend, each kind with a count:

- **Week won**: winning a week.
- **Duel won**, named by lift ("Bench duel won").
- **League week**: the most points in a league week; equal points all get it.
- **Season champion**: the most points over a 12-week season, counting each member's best 10 weeks, so one missed week does not decide it.
- **Goal reached**: every member of a goal the group met.
- **Rematch won**: winning a rematch against the person who won the first one.
- **Plan kept**: training every planned day of a week or a league week, win or lose, from the frozen plan. Days past the plan add nothing. It is listed first in the case, with Goal reached, because anyone can earn it.

In the lifter's own case a trophy opens its story: how many times, the date of the first, and each time it was won with who it was against and the score, each opening that result's page. A friend's case shows the trophy and its count only.

A tie earns no Week won or Duel won. Trophies are drawn in ink, the same as every other mark, never gold (a trophy for a week won, a medal for a league week, a crown for a season, a rosette for a rematch, a checked seal for Plan kept), and a friend sees only the trophy and its count, never who it was won against.

**Starting one.** A challenge to one friend waits until they accept, at the top of Friends on their Today, for 3 days. A league or goal starts with whoever accepted by its first day, provided at least 2 have. Declining is silent. Sending and accepting are the two taps that wait on the server, because the limits (one of each kind per pair, 3 leagues, a duel lift each side has trained) are checked against everyone's data there. They answer within 10 seconds or say the phone is offline, never waiting for a network the way sync does, and show no spinner: the button reads Sending, or Joining, until the answer. Declining, pausing and leaving write on the phone and sync like any other change.

Until push notifications exist, Friends notifications are local ones the phone posts from what it synced: "2 days left" in a running challenge, at most one a day, and "Your workouts duel with Alex is in" once when a result arrives, for the newest result that ended in the last two days and was not on the phone before, never on a first sync or a restore. The result's own switch is in You › Notifications. The notification keeps the outcome for the result page, which plays each member's days in, then lands the scores, who won and the trophy, the reader's line first, with Rematch (from the Monday) and Share. A shared result card shows the reader's own score and names everyone else only "a friend". Results keep each member's days trained and planned, and which days, so the page can replay them. Once push exists, its RFC caps Friends notifications at two a day in total, highest priority first: a result, a cheer, then "2 days left".

### 7. Share a moment

Share turns a new best, a workout, a week, a month or a year into a card, flat blue or black, drawn on the phone in square, story and over-a-photo sizes. A new best is one big number beside the lift's drawing. A workout lists every lift once with its top set as `load × reps @ RPE`, the unit named once over the sets, and a gold star on a new best; it is shared from Workout complete, with the biggest new best beside it, and from any past day in History. A month or year lists the lifts that moved, in percent, under a bar for each week or month. Show weights off swaps each load for the sets done. A card that lists lifts can go as plain text instead. With an account, the share also carries the lifter's friend link. Messages shows the link's preview, and tapping it opens Topset at "Add Sam as a friend?" [[5]](#sources). The preview is a picture with "Train with Sam on Topset". The link page says what the two get, opens Topset, and says to open the link again once Topset is installed; Safari adds Apple's own App Store bar. Without an account, only the image is shared.

### 8. Month and year recap

On the 1st, the lifter's own month (days trained against the month before, days in each week, lifts that moved, new bests) is built on the phone from local data, as Home already does. A new best is a day whose est. max beats every earlier day of that lift in the six months before, as on the Friends screen, and a lift moved when its best in the month beat its best in the three months before. From the 1st to the 7th, Highlights on Today leads with last month's recap until it is opened. History opens the recap under each finished month, and the Friends screen links last month's. A year has a recap too, once two of its months have a workout: a bar for each month, days against the year before, and lifts measured from the best of their first four weeks trained in the year, because a lift new that year has no months before it. January offers the year's before December's, and History keeps it under December. For a lifter with friends, Friends in that month follows, with three awards (most consistent, most strength gained, most new bests). It comes from the server under the same switches, read with the tab and kept on the phone, so the recap opens at once. Most consistent is the largest share of each lifter's own planned days, capped at all of them, with more days breaking a tie; most strength gained is the mean percent each lifter's lifts moved on their own three months before. A tie gives the award to everyone tied, and nobody is ranked.

### 9. Where the code lives

The bar and the trail are drawn in `DesignSystem` (`LoadedBar`, `TrailStrip`). The bar is a stack of still pictures rendered once from a 3D model, one for each part and plate thickness, tinted and moved into place, because a live 3D scene on Today would cost power and start-up time for a picture that changes a few times a day.

A new Swift target (a module compiled on its own, like one package in a pnpm workspace), `Friends`, holds Today's Friends section, the Friends screen, a friend's page, adding, challenges and the share card. It depends on `DesignSystem`, `Store` and `Training`, and its screens read from `Store` (RFC 0002). Friend data is cached in the phone's database so Friends opens instantly (RFC 0008). The API gets `/v1/friends/*` routes over a `friends` service, plus tables for links, friendships, blocks, reports, cheers, challenges, challenge members and frozen plans, and the four switches in settings. The levels live in `packages/training`, with fixtures that the Swift port also runs. Challenge scoring lives there too, run only by the server: the phone shows stored results and the server's scores, so it has no port. Challenges add tables for challenges, members, frozen plans and results; trophies and the record are read from results.

### 10. Runs with friends

Added 2026-12-20. Runs are workouts of Outdoor Run or Treadmill Run (RFC 0024, part 8), so friends already see them as days trained. This part adds three things around distance. Friends see distance and mile time, never heart rate, splits or a route.

**A weekly miles duel** (two people, Monday to Sunday): whoever runs more distance wins. With "Even it out" on, each side scores their distance as a percent of their own weekly average over the 4 weeks before the start, to a whole percent, so a 10-mile week against a usual 8 (125%) beats 15 against a usual 15 (100%). A side with no runs in those 4 weeks uses 5 km a week. Equal scores tie. A win adds a **Miles won** trophy and counts in the record between the two, like a week.

**A monthly miles goal** (2 to 30 people, one calendar month): the sum of everyone's distance against a goal set when it starts. Topset suggests the group's distance last month plus 5%, rounded to a whole mile (or 5 km), and 20 miles a member when nobody ran; whoever started it can change it until the 1st. There is no ranking: the page lists You first, then everyone by name with their distance. Reaching it adds a **Miles goal reached** trophy for every member. Someone who leaves keeps what they ran in the sum.

**A miles race** (added 2026-12-21; 2 to 30 people, 4 weeks from the Monday it starts in): whoever runs the most distance over the 4 weeks wins, with no pace and no "Even it out", because a group of runners has no one usual week to judge by. Each week is also scored on its own, most distance first, and stored like a league week, so the board can show last week's top three; a week earns no trophy. The race as a whole is final 12 hours after its last day and adds a **Miles race won** trophy to whoever ran farthest; equal distances tie and earn none. The board leads with the reader's place over the race and the distance to the next place, lists everyone by their total with this week's distance under each name, and shows the top 3 and the reader with the people either side, like a league. Someone who leaves keeps what they ran. There is no limit on races at a time beyond the 30 people in each.

**Running clubs.** A club is a named group of up to 30 people (members and open invites together) with a monthly miles goal. Whoever makes it invites their friends; a member can invite their own friends too, so members need not all be friends with each other, and they see each other by first name and initial only. A lifter is in at most 3 clubs. Each month's goal is made the first time anyone opens the club that month, suggested as above from what its members ran the month before; the club's maker can change it any time in the month, and once the maker leaves, the member who joined first can. A member's runs count from the day they join to the day they leave, so someone who leaves keeps what they ran in the sum. The distance is summed from members' runs whenever the club is read, so a run fixed later still counts, with one grouped query over run sets only (never anyone's lifts), separate from the Friends loader. The club page shows the month's bar, everyone's distance this month (You first, then by name), and the club's last 12 months with whether each goal was reached. Clubs never rank members and give no trophies: a club's month is its own record. Joining, leaving and setting the goal wait on the server, like starting a challenge.

**A club is a monthly group challenge.** Added 2026-12-21. Every game with friends is a challenge: a duel with one friend or a group. A club is the group running challenge that repeats: "Miles together, every month". It is started from the group side of the start sheet, and it sits in the same list as every other challenge, on Today, on Friends and in All challenges: an invite under Needs you with Accept and Not now, a running one by the end of its month, with the repeat glyph and "every month" in its line. Its page is the club page, unchanged, and it keeps its own tables and rules (30 people, 3 at a time, a goal each month, closing after quiet months). There is no separate Running clubs screen, and the app says "group", never "club". The one-month miles goal is no longer offered from the start sheet, because a monthly group does the same job; ones already running finish as before.

**Club states.** Added 2026-12-20. A member row is joined, invited, declined (Not now) or left. The club page lists who is in with this month's distance, the days they ran and each day's moving time (never heart rate, splits or route), then who is invited and who said Not now, with who invited them and on which day. Someone who said Not now can be invited once more; after a second Not now an invite changes nothing. An invite no one answers ends with the month after next: it then counts as nobody against the 30, can't be accepted, and the club may invite that friend again. The maker can rename and delete a club; once the maker leaves, the member who joined first can rename it and set its goal, and nobody can delete it. Deleting removes the club, its members and its months at once. The last member leaving ends the club the same way. A club with two whole months after it was made in which nobody ran shows the day it closes (the end of this month) unless someone runs; after three such months it closes the next time any member opens it. Closing sets the club's closed day and keeps its rows, so a mistaken close can be undone; a closed club leaves every list, takes no actions and stops counting toward a lifter's 3.

**Goal choices.** Added 2026-12-20. The goal sheet offers Easy, Challenging and Stretch: 90%, 110% and 125% of what the members in the club usually run in a month, in whole miles or km, each at least one more than the last. A member's usual month is the average of their last 3 whole months that had runs, from any run, in the club or not. With no runs from anyone the choices are 20, 30 and 40 miles (30, 50 and 70 km).

**Ran with.** On a run's page, Add who you ran with picks friends, with friends whose own run started within 30 minutes of it listed first. Each friend gets one ask, shown at the top of their Friends screen with the run's distance, time and day. Yes links their own run that started within 30 minutes, or, when they have none, adds one to their log with the same distance and time and no heart rate or splits; Not me says no and nobody is told. Each run's page then lists who ran it with you, "Ran together" once both said yes and "Asked" while waiting; either runner can remove a link, which leaves any added run in the log. Each friend page counts runs together this month and the reader's distance on them. In Latest each run still shows as its own workout.

Scores, goals and requests are computed and stored by the server like other challenges. Requests and invites are two taps that wait on the server with the same 10-second rule as part 6.

## Research

### Sources

1. [Zhang et al. 2016, Support or competition? How online social networks increase physical activity: a randomized controlled trial](https://pmc.ncbi.nlm.nih.gov/articles/PMC5008041/). Peer-reviewed (Preventive Medicine Reports), 790 participants, four arms.
2. [App Review Guidelines, 1.2 User-Generated Content](https://developer.apple.com/app-store/review/guidelines/). Official documentation.
3. [How the DOTS score is calculated](https://dots-calculator.pages.dev/blog/how-dots-score-calculated). Secondary write-up of the DOTS formula and its published coefficients and body-weight ranges.
4. [World Powerlifting Congress, Glossbrenner formula and masters age multiples (McCulloch numbers), 2026](https://worldpowerliftingcongress.com/wp-content/uploads/2026/02/Glossbrenner-Formula-2026.pdf). Federation rulebook document.
5. [Apple, Supporting associated domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains). Official documentation.
6. [Fitness Volt, Bench press vs deadlift strength standards](https://fitnessvolt.com/strength-standards/compare/bench-press-vs-deadlift). Industry dataset of self-reported lifts, by body weight.
7. [Strength Level, squat strength standards](https://strengthlevel.com/strength-standards/squat-vs-behind-the-back-deadlift). Industry dataset of self-reported lifts.
8. [Latella et al. 2020, Long-term strength adaptation: a 15-year analysis of powerlifting athletes](https://pmc.ncbi.nlm.nih.gov/articles/PMC7448836/). Peer-reviewed (Journal of Strength and Conditioning Research), 1,897 competitive lifters' meet results.
9. [Kraemer and Ratamess 2004, Fundamentals of resistance training: progression and exercise prescription](https://paulogentil.com/pdf/Fundamentals%20of%20Resistance%20Training%20Progression%20and%20Exercise%20Prescription.pdf). Peer-reviewed review (Medicine and Science in Sports and Exercise 36(4):674–688), restating the American College of Sports Medicine's 2002 position stand.

The thresholds in sources 6 and 7 come from users' self-reported lifts, not measured ones.

### What we learned

1. Peer comparison raised attendance by about 62% over control. Support from a team without comparison did not differ from control [[1]](#sources). The design leads with comparison but makes it fair and friendly, with no rank numbers outside opt-in games. The paper's per-week attendance figures do not match its per-participant ones, so only the adjusted effect is relied on.
2. Apps where users see each other's content must filter objectionable material, offer reporting and blocking, and act on reports [[2]](#sources). Display names are the only free text that crosses between lifters, which keeps the moderation surface to one field.
3. DOTS scores a powerlifting total with one polynomial in body weight per sex, valid from 40 kg to 210 kg for male lifters and from 40 kg to 150 kg for female lifters [[3]](#sources). It has no single-lift standards. It does give a body-weight curve. Bending the male squat standards along it for a 65 kg woman gives 247 lb at Advanced and 311 lb at Elite, against 232 lb and 303 lb in the published female standards [[7]](#sources). The curve runs higher at the lower levels (94 lb against 71 lb at Beginner), so female thresholds are slightly strict for new lifters.
4. Masters multipliers start at 1.000 at 40 and reach 1.225 at 55 and 1.340 at 60 [[4]](#sources). The federation documents read for this RFC publish no junior table, so the design applies no adjustment under 23.
5. A universal link opens the app when it is installed and the web page when it is not. The app's associated-domains entitlement already names `mcp.gettopset.app` [[5]](#sources).
6. Men's powerlifting totals rose about 54.75 kg, or 10.7%, a year, and women's about 43.8 kg a year. The weakest quarter of men gained about 77 kg a year against 37 kg for the strongest [[8]](#sources), so stronger lifters gain more slowly. These are meet totals of competitive lifters, so they anchor the trained rows of the pace table and not the beginner rows.
7. Strength rose about 40% in untrained people, 20% in moderately trained, 16% in trained, 10% in advanced and 2% in elite athletes, over studies lasting from 4 weeks to 2 years [[9]](#sources). The spread of study lengths means only the ratios between levels are used, not the percentages themselves.

## Alternatives considered

**A feed with posts and comments.** A feed is the most familiar social design and gives the most reasons to open the app. It also brings moderation, strangers and performing for others, and it would make Topset host conversations that Messages already handles. Cheers plus a Messages button keep the encouragement and drop the hosting.

**Raw-weight leaderboards.** These are simple, and powerlifters understand them. They rank by body size and sex, so most lifters lose every week, which is the opposite of the push to keep showing up.

**A single strength score (one number for the big three).** One number is easy to chase. It needs all three lifts, though, and it hides which lift moved. Per-lift levels work for a lifter who only benches.

**A Friends tab that appears with the first friend.** This was built first. It kept the tab bar at four for lifters with no friends, but for everyone else it added a fifth destination for a feature they open a few times a week, and a tab that comes and goes is unusual on iOS. A card on Today puts the week with friends where the lifter already looks every day.

**An always-on fifth tab.** A fixed tab is easier to find and to explain, which is why some fitness apps keep their sharing tab permanently. It costs every lifter who never adds anyone a tab and an empty state for good.

**Raw percent in a lift duel.** Raw percent is the simplest to read. A beginner gains several times faster than an advanced lifter, though, so raw duels between levels are decided before they start. Pacing by level keeps any two friends in the same game.

## Tradeoffs and risks

- Friends is one push away from Today rather than a tab. Revisit if lifters with friends report not finding their friend list or past challenges.
- Strength standards built from self-reported lifts may run high, and the duel pace table is derived from ratios rather than measured by level. Both live in `packages/training` and can be retuned without changing the data model.
- Without push notifications, a cheer is seen only when the app next opens. Push needs its own RFC (a service, certificates and opt-in).
- A profile photo is a small image kept in the database rather than in a file store. At 320 pixels a side it is tens of kilobytes, and a phone asks for one again only when it changed; a file store is worth its own decision if photos ever grow.
- Scores computed on read cost server time on each read. A league of 12 over a 12-week season reads at most 12 × 84 days of sessions. Every `/v1/friends/*` read has a p95 budget of 300 ms, the same as an MCP read (RFC 0008), as an entry in `perf-budgets.json` with the API test that measures it. Revisit, by storing weekly scores, if a read passes it.
