# Topset roadmap

What is left to build, in order, toward an app Connor uses for his own
training: one user to start, with real accounts and per-user data from day one
so more people can join later without a rewrite.

## How to use this file

- Every task is a checkbox. Tick it when it lands.
- Each section is one small chunk of work, about one thread or one sitting.
- When every box in a section is ticked, move the whole section below the
  divider at the bottom, under **Done**.
- 🙋 means Connor has to do it (accounts, money, his phone, a decision).
  🤖 means an agent thread can do it alone.
- Sections are in the order to do them. A milestone ends with a check you can
  run yourself.
- Where this file and the design canvas disagree on what is decided, the canvas
  wins; fix this file.
- Every choice Connor still has to make is listed under **Waiting on Connor**,
  just below. A thread that puts options on the canvas or asks him to decide
  adds its line there in the same change, recommended option first. The thread
  that builds the pick, or records the answer, deletes the line.

## Waiting on Connor

Each pick is drawn on the
[design canvas](https://claude.ai/artifact/QqjKLdw2gqvCJnHsGu5Pbr), under an
"Options to pick" title at the bottom of the page linked. Reply in the thread
named, or tell any thread.

### Design picks

- [ ] 🙋 **Look over the new Home on your phone** (since 16 Dec; thread
      "Redesign the Home page"; [Home page](https://claude.ai/artifact/QqjKLdw2gqvCJnHsGu5Pbr#page-home10)).
      You picked A · Summary with a week calendar on top; it is built per
      [RFC 0027](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0027-home-as-a-summary.md). On the next TestFlight
      build, check the week strip's lifted and planned days, Today's lifts,
      Waiting on you, Your progress with See all, and Edit Pinned, and say what
      feels off.
- [ ] 🙋 **Check the end of a rest on your phone** (since 17 Dec; thread
      "Show rest and next set on the Lock Screen";
      [Widgets and notifications page](https://claude.ai/artifact/QqjKLdw2gqvCJnHsGu5Pbr#page-dir2x),
      boards LR.1 and LR.2). On the next TestFlight build, with Apple Health
      allowed, log a set, lock the phone and put it in a pocket. When the
      rest ends the screen should wake on Rest over with one chime, with no
      notification. iOS asks once about workout data while locked. Say if it
      stays dark: then the Live Activity only changes silently.
- [ ] 🙋 **Feel the delight pass on your phone** (since 15 Dec; thread
      "Design delight: haptics, sounds, record moments"). On the next
      TestFlight build, log a set, finish a rest, beat a best and finish a
      workout, then try You › Sounds and haptics. Say which taps or notes
      feel off and they get retuned.

### Try on your phone

On the next TestFlight build.

- [ ] 🙋 **The pinned cards** (since 26 Dec; thread "Redesign the pinned
      widgets"): on Today open See all and look at each card, then Edit and add
      the ones you haven't pinned. Say if a number is hard to read over its
      picture, or if a picture doesn't say what its number does.
- [ ] 🙋 **Train a program with a friend** (since 26 Dec; thread "Design training
      a program with friends"): on your program's page tap Train with a friend
      and send the link to someone with Topset. Once they start it, open the
      line under Start on Train: a pin each, and a tap on a plate shows that
      workout lift by lift. Say if a name on a plate is hard to read.
- [ ] 🙋 **The first-day guide** (since 23 Dec; thread "Build a first
      sign-in guide"): open You › Guide › Practice the basics and go through
      every page, then read a few topics. Say if a card covers what it points
      at. To see it as a new lifter does, sign up with a test account: setup is
      now two short pages, and Today offers the practice, your old workouts,
      your gym and your AI under the workout.
- [ ] 🙋 **Kilograms**: switch to Kilograms in You › Units and equipment and
      log a set; loads, plates and widgets should read in kilograms.
- [ ] 🙋 **Workout pace**: log a lift's last set and see whether the short
      pause before the next lift feels right. Then lock the phone when the next
      set still needs a number: the Lock Screen's pencil should open the
      workout.
- [ ] 🙋 **Siri and the Action button**: with the phone locked, say "Log my set
      in Topset" during a workout, then set Settings › Action Button ›
      Controls to Topset's Start workout and press it. Say if a phrase isn't
      understood.
- [ ] 🙋 **Body**: log your weight and waist in You › Body, then check they
      show in the Health app.
- [ ] 🙋 **The Train tab** (since 24 Dec; thread "Separate cardio from lifting
      workouts"): start your next workout from its blue button, then a walk or
      a class from its picture. Say if either takes a tap too many.
- [ ] 🙋 **Track a run**: Train › Cardio › Outdoor walk, allow location,
      walk around the block with the phone locked (AirPods Pro 3 or a heart
      rate strap on, if you have one), swipe to Splits and the Map, Pause,
      End. Check the distance, mile time, splits and heart rate on the summary
      and in Health.
- [ ] 🙋 **Track a class** (since 24 Dec; thread "Add every kind of cardio"):
      Train › Cardio › Spin class, with AirPods Pro 3 or a strap on. Lock
      the phone for a few minutes, then End and pick how hard it was. Check
      the time and heart rate on the summary, in History and in Health.
- [ ] 🙋 **Your path on the map** (since 23 Dec; thread "Show your path on the
      map"): start an outdoor walk and swipe to the Map. A blue line should
      show from the first steps, and the map should move out as you go, with
      the whole path above the bar.
- [ ] 🙋 **Where you walked** (since 25 Dec; thread "Show where I walked"):
      start an Outdoor walk, allowing the routes Apple Health asks about, and
      save it. The map shows on the finished screen and on the walk's page in
      History › Cardio, and a tap opens it to zoom in.
- [ ] 🙋 **A run that survives** (since 22 Dec; thread "Never lose a run in
      progress"): start an outdoor walk with music playing and lock the phone.
      The Lock Screen should show time, distance and mile time moving, and
      Pause should work there. Swipe Topset away in the app switcher, walk two
      minutes, open it: the walk should be back with those two minutes and
      their distance. At a mile the music dips and a voice says your time; try
      a treadmill too, where it may stay quiet with the phone locked.
- [ ] 🙋 **Runs**: with Apple
      Health allowed again (it now asks for workouts, distance and heart
      rate), check that a run your watch or running app saved shows on
      History › Outdoor Run with its mile time and splits.
- [ ] 🙋 **Challenges** (since 24 Dec): with a friend on Topset, tap + on
      Friends and start one of each: Tug of war, Raise the bar, Walks and
      runs with Head start on, and All cardio. Finish a workout and check it
      pulls the rope your way on Workout complete. On a run's page tap Add who you ran with; they see
      the "ran with you?" ask on Friends.
      With two friends, tap both faces: it starts when one says yes, everyone
      has a place, and ⋯ Leave goes without ending it for them.
- [ ] 🙋 **Friends on Today** (since 24 Dec): with a challenge on, its picture
      shows there and opens it; with none on, your friends' faces do. See all
      opens Friends, and What friends see has no Workouts switch any more.
- [ ] 🙋 **Friends' last 3 months** (since 25 Dec): on Friends, each friend has
      a dot for every workout. Tap one for their workouts, then a workout for
      its lifts, with weights unless they turned them off.
- [ ] 🙋 **Friends' weights** (since 26 Dec): Today asks once whether to show
      friends your weights; tap Show. Ask Justin to update Topset and do the
      same, then check their Back Squat reads in weights, set by set like yours.
- [ ] 🙋 **A friend's lift, from Friends** (since 25 Dec): on Friends, open a
      friend, then one of their Lifts, and check it loads. Lifts in History are now
      yours alone, with no faces to switch to.
- [ ] 🙋 **Strava runs with friends** (since 20 Dec; thread "Design running clubs
      and mileage challenges"): in Strava, go to Settings › Manage Apps and
      Devices › Health › Send to Health. Record a run with Strava while Topset is closed; it
      should appear in History "· Strava" and on the friends' trail without
      opening Topset. You › Wearables lists Strava. If
      the TestFlight upload fails on signing, enable HealthKit Background
      Delivery on the app id at developer.apple.com.
- [ ] 🙋 **Treadmill distance from steps** (since 20 Dec; thread "Design running
      clubs and mileage challenges"): do one outdoor walk of 10 minutes or
      more, then a treadmill walk with the phone in a pocket; distance, mile
      time and speed should climb live. Compare with the treadmill's display
      and use Edit beside the distance if it's off, mid-walk too. Since 23 Dec:
      set the phone down on the treadmill for two minutes and the distance
      should keep climbing at your pace. Also tap the
      chevron during a run and check the bar above the tab bar. Since the
      21 Dec fix: distance moves within the first few seconds; heart rate
      shows its red trace beating (AirPods Pro 3 or a strap live, a Watch or
      Whoop every few minutes); End asks only Save or Discard.

### Other decisions

- [ ] 🙋 **A strength coach to check the training rules** (since 24 Dec; same
      thread): recommended a coach who will also put their name to them. Say
      who you'd like, or a thread lists five to ask.
- [ ] 🙋 **Where feature specs with acceptance criteria live** (Milestone 3),
      so a check can trace each one to a test. They are on the canvas today.

### Decide before launch

Nothing here is needed while the app is only for you (since 24 Dec; thread
"Plan a bigger Topset roadmap").

- [ ] 🙋 **Free logging, paid coaching?** Recommended: reopen it, because Hevy
      gives logging and the AI connection away. Until you say so, your 21 Dec
      pick stands: one plan, no free tier.
- [ ] 🙋 **Who does the outside security check.** Recommended: a thread brings
      three firms with prices once stage 2 starts.
- [ ] 🙋 **Android.** Recommended: wait until the iPhone app holds on to people.
      Today it is iPhone only.

### List Topset in Claude and ChatGPT

- [ ] 🙋 **Reviewer password, then submit to both directories** (since
      19 Dec; thread "List Topset in Claude and ChatGPT directories"). Steps
      under "Listed in Claude's and ChatGPT's directories" below.

### Cap spending on every service

Each account stops, not bills more, when something floods it. The API refuses
floods itself (60 requests a minute per address before sign-in, 600 per
lifter, 1 MB bodies), Railway runs it at 1 vCPU and 1 GB at most, and since
17 Dec every request comes through Cloudflare's "Cap requests per IP" rule
(300 per 10 seconds). Supabase (30 emails an hour), Resend and Sentry are on
free plans with no card, and GitHub's budgets are $0 with usage blocked. One
step is left (thread "Cap spending and lock down third-party services"):

- [ ] 🙋 **Railway hard limit.** Today the trial's $5 credit is the cap. When
      you move to Hobby: Workspace › Usage › Set usage limits, email alert $8,
      hard limit $10. At the hard limit Railway stops the API until the next
      month.

### App Review

Topset 1.0 (build 568.1) was submitted on 18 Dec, and Connor pulled it on 24 Dec
because launch is about June 2027. App Store Connect calls that Developer
Rejected, and nothing goes live until it is submitted again (see First users,
part 2). App Store Connect is filled in from
the [design canvas](https://claude.ai/artifact/QqjKLdw2gqvCJnHsGu5Pbr#page-foundations)
boards 0.19 and 0.20; the screenshots are in the project files under
`app-store/screenshots-6.3/` (1206 × 2622, the size the version page's iPhone
slot takes). It is iPhone only (no Mac or Vision Pro), in 174 countries (not
China mainland, which needs a security assessment and an AI filing first),
EU non-trader, and not a medical device.

- [ ] 🤖 **Build with the iOS 27 SDK (Xcode 27) before April 2027.** Apple's
      warning ITMS-90725 on build 568.1: uploads built with older SDKs stop
      being accepted then. Move the macOS runner and `.xcode-version` once
      Xcode 27 is out.
- [x] 🙋 **Read and OK the privacy policy** (Connor OK'd 18 Dec) at
      [mcp.gettopset.app/privacy](https://mcp.gettopset.app/privacy), and
      glance at [Help](https://mcp.gettopset.app/support) and
      [Terms](https://mcp.gettopset.app/terms). Say what to change; a thread
      edits `apps/api/src/http/privacyPage.ts`.
- [x] 🙋 **Send mail as support@gettopset.app** from Gmail (done 18 Dec):
      SMTP `smtp.resend.com`, port 465 (SSL), user `resend`, a Resend API
      key. Mail to support@ lands under the Topset Support label, and replies
      go out from support@.

## Roadmap: a great app, then launch, then grow

Connor wants Topset to compete with Hevy, Strong, Apple Health and Google
Health, and picked **strength first, then health** (24 Dec; thread "Plan a
bigger Topset roadmap"). He doesn't plan to launch to real users for about six
months, so **the app gets great first, and the work that keeps strangers safe
comes just before launch** (Connor, 24 Dec). The reasons, rivals and sources
are in the [big roadmap](https://claude.ai/artifact/NL16PMue3x9mn67P4CfCr7).
A line becomes its own section when work on it starts, and every screen is
picked on the canvas first.

### Stage 1: a great app (now to about June 2027)

**Done when the live workout, Today, History and Programs each meet the
feature-ready bar under Outcomes, and Connor trains for a month, Watch
included, without finding anything he wants fixed.** In this order:

**Everyday screens**

- [ ] 🤖 Hold the live workout, then Today, History and Programs, to the
      feature-ready bar (Outcomes 1, 4, 5 and 6).
- [x] 🤖 "I have 25 minutes": Short on time in Today's ⋯ cuts today's workout,
      and the clock cuts a running one, to two sets of the lifts that matter most.
- [x] 🤖 A missed day can be moved, joined to another day or skipped, in one
      tap on Today, or by holding any day of this week in the program.
- [x] 🤖 Two phones in the same workout keep both sets of changes: a set logged
      on either stays, and finishing on one finishes both.

**Coaching nobody else matches**

- [x] 🤖 **The one thing holding you back**: after a week, Topset checks
      limits, missed muscles, eating, effort, rest and tiredness before it
      asks for more sets, shows the proof and fixes it in one tap (Connor
      picked A · One answer, with the proof, 24 Dec). Try it with
      `pnpm ios:run --seed stuck`.
- [x] 🤖 **Every muscle covered from every angle**: the ready-made muscle
      programs train every job a muscle has, or say what waits, and a running
      program that leaves one out gets an offer after a week.
- [x] 🤖 Bring up a muscle: six weeks with more sets for one or two, while the
      rest hold on fewer.
- [x] 🤖 **Gaining, holding or losing weight**: twelve weeks on a trail from
      the lifter's own weigh-ins, with one change to eating when the pace is off
      (Connor picked A · Your weight on a trail, 24 Dec). Try it with
      `pnpm ios:run --seed gaining`.
- [x] 🤖 **Each lifter's own number of sets** for each muscle: what a lift gained
      on each number, and one tap back to the best (Connor picked A · The number,
      with the proof, 24 Dec). Try it with `pnpm ios:run --seed own-sets`.
- [x] 🤖 **"This hurts"** on a lift mid-workout: an easier lift takes its place,
      Today asks a week later, and it comes back lighter over four workouts
      (Connor picked A · Swap it now, build back later, 24 Dec). Try it with
      `pnpm ios:run --seed sore`.
- [x] 🤖 **25 ready-made programs**, up from 6: five each for muscle all over
      and home (dumbbells, barbell, kettlebells, bands, no weights), four to get
      stronger, seven that put one area first and four short on time. Tests hold
      each to its weekly sets, every muscle's jobs and its own equipment. A home
      with one kind of weight gets the program written for it, and Train has them
      all on shelves (Connor picked A · Shelves, 24 Dec)
- [x] 🤖 **Eight more ready-made programs**, 34 in all, for lifters the first
      ones missed: First Barbell Lifts, First Push-Up, After a Long Break, Easy
      on Your Lower Back, Push, Pull, Legs, and a For your sport shelf with
      Stronger Runner, Stronger for Sport and Powerlifting.
- [x] 🤖 **Programs written as a percent of the lifter's max**: a max that holds
      four weeks and steps up on the lifter's yes, a Percent of max choice in the
      editor, and the ready-made Strong by Percent (Connor picked A · A steady max
      that steps up, 25 Dec). Try it with `pnpm ios:run --seed percent`.
- [x] 🤖 **A max day**: pick a day and the big lifts to test, and the running
      program builds up to it for six weeks, then three attempts each pick the
      next (Connor picked A · Your program builds to it, 26 Dec). Try it with
      `pnpm ios:run --seed max-day`, or `max-week` for the week before.
- [x] 🤖 **Lifting around your runs**: after a long or hard run, Today offers to
      move the leg day right behind it, this week or every week, or to do two
      sets of each leg lift (Connor picked A · One offer after a long run,
      26 Dec). Try it with `pnpm ios:run --seed long-run`.

Also here: the open boxes in Coaching that learns you, and in Smart
progression, calibration and warm-ups.

**Apple Watch**

- [ ] 🤖 The Watch app: every step is under Close the gaps with big workout
      apps › Apple Watch app.
- [ ] 🤖 After it: runs and other cardio with the phone left at home.

**Your AI, deeper than theirs**

- [x] 🤖 Paste a coach's program, or a photo of one, into your AI and get it in
      Topset.
- [ ] 🤖 A weekly review your AI writes on its own schedule.
- [ ] 🤖 Ask Siri about past lifts, and find lifts from iPhone search.

**Friends and health**

- [x] 🤖 A program shared as a link a friend can open and start, and the same
      program run together.
- [x] 🤖 One weekly answer across lifting, cardio, sleep and body weight:
      one thing to change on Monday, or nothing. See it with `pnpm ios:run
      --seed short-sleep`, `more-runs` or `all-good`.
- [ ] 🤖 Losing weight while keeping muscle, with protein read from Apple
      Health.

### Stage 2: ready for strangers (before launch)

**Done when every line here is proven, not just built.**

- [ ] 🤖 Daily database backups, with a restore practised and written down.
      Supabase's free plan has [none](https://supabase.com/pricing); Pro is $25
      a month.
- [ ] 🤖 A practice copy of the server and database, so a change is tried
      there before the real one.
- [ ] 🤖 A "please update" screen the server can ask for, to retire an app
      version that is broken.
- [ ] 🤖 Turn a feature off from the server without an App Store release.
- [ ] 🤖 An alert when the server is down, and a public status page.
- [ ] 🤖 A load test with 10,000 simulated lifters, then a second server.
- [ ] 🤖 An outside security check of sign-in, the AI connection and health
      data.
- [ ] 🤖 Private counts of how many lifters finish a first workout and still
      train in weeks 4, 12 and 19: counts only, no training data (RFC 0015).

Also here: Topset Pro, Free access for people Connor invites, Later › Feedback
replies, and Listed in Claude's and ChatGPT's directories.

### Stage 3: launch and grow

**Done when 100 strangers have each logged three workouts, then when over half
of beginners still train at week 19 and a quarter after a year.** In the study
above, half had stopped by week 19 and 10% were left after a year.

- [ ] 🤖 **Lifters bring lifters**: web pages for programs and exercises, and
      gym groups. Also: First users, Referral codes.
- [ ] 🤖 **Published scores** for how well each AI coaches with Topset.
- [ ] 🤖 **Coaches**: a coach sees a lifter's training and sends programs,
      then a web dashboard, then teams and gyms on one bill.
- [ ] 🤖 **More people**: Spanish, Portuguese, German, French and Japanese,
      training on the web, an iPad layout, and Android last if Connor picks it.
- [ ] 🤖 **More of health**: programs for pregnancy, after birth and over 60.

## Outcomes

Big goals Claude plans and runs end to end, ranked. Connor picks one; a
thread then owns it until every line of its bar is proven. **Connor picked
1 · The live workout first (21 Dec).** Each outcome turns
into its own checklist sections lower in this file once picked, and the
sections named on its Covers line fold into it.

### How an outcome runs

1. **Measure.** The thread scores today's app against the bar, line by line,
   with numbers from CI (Sweep, `pnpm ios:perf`, journey tests), and posts
   the scorecard in its thread.
2. **Design.** Every visible change is drawn on the canvas first. Connor picks
   or says the canvas looks good; nothing visible is built before that.
3. **Build.** Batched PRs, merged as they land, each with its tests.
4. **Prove.** Every bar line is green in macOS CI, then Connor checks it on
   his phone from TestFlight. Cloud threads can't compile Swift, so a line
   counts only once macOS CI has run it.
5. **Hold.** The bar's checks stay in CI (perf budgets, audits, journeys) so a
   later PR can't quietly undo it. The weekly Apple critique scores against it.

### The feature-ready bar

Every screen outcome below must meet all of this, on top of its own lines.
It is what Apple's editors look for (design, experience, accessibility,
innovation) turned into checks, compared against Apple's own apps (Fitness,
Health, Stocks, Reminders) and the best workout apps (Strong, Hevy, Fitbod,
MacroFactor).

- **Instant**, in a Release build on the CI simulator: every RFC 0008 budget
  for the screen met (tap to change next frame, at most 8 ms main thread; no
  hang of 250 ms; hitches at most 5 ms a second), and no spinner anywhere.
- **Accessible**: zero issues in Apple's accessibility audit, light and dark,
  default and the largest text size; no truncated text at the largest size;
  a VoiceOver UI test completes the screen's main job.
- **Native**: system controls, sheets, menus, search, swipe actions, zoom
  transitions and tab bar behave like Apple's apps; every Apple critique fix
  for the screen is built.
- **Complete without AI**: the screen's no-AI state is designed and tested
  first; an empty AI section takes no space.
- **Matches the canvas 1:1**: each Sweep screenshot sits beside its canvas
  board with no differences left that Connor hasn't approved.
- **As few taps as the best rival**: the screen's main job takes no more taps
  than the best of Strong, Hevy or Fitbod (counted from their current
  screens and docs; Connor confirms any count he doubts).
- **Never loses data**: killed, offline or out of storage, nothing typed is
  lost, with a test for each.
- **Says what helps**: every string passes the voice rules, loads go through
  the one formatter, and the screen is ready to translate (String Catalog).

### Ranked

1. **The live workout is App Store feature-ready.** The screen used most,
   and the one Connor cares about most mid-set.
   - Logging a set as planned takes one tap; changing a number and logging
     takes at most three. Log a set within 50 ms, resume within 150 ms.
   - Log the next set from the Lock Screen Live Activity without unlocking.
   - A UI test logs every exercise type (weight, bodyweight, timed, carry,
     cardio, assisted), a superset and warm-ups (`LiveWorkoutJourneyTests`,
     in `pnpm ios:journey`).
   - Kill the app mid-set in airplane mode: it reopens on the same lift and
     set, with nothing lost (the same tests).
   - Swiping between lifts, rest timer, ⋯ menu, keypad and summary each meet
     the bar.
   - Needs Connor: OK each canvas change; log three real workouts on
     TestFlight and say where he hesitated.
   - Covers: Apple critique fixes (Workout), Info sheets (RPE), Smart
     progression warm-ups.
2. **A new lifter's first week is great without AI.** First impressions
   decide whether anyone stays.
   - Install to first logged set in under 60 seconds, with only goal and
     experience asked.
   - First-time lifts calibrate in one session; week 2 targets come from the
     rules and read as sensible to a coach (checked against RFC 0023's
     examples).
   - The scripted first week (API suite and `pnpm ios:journey`) runs in CI on
     every PR touching the app.
   - Needs Connor: have one person who has never seen Topset set it up while
     he watches.
   - Covers: Welcome back on sign-in, setup Apple critique fixes.
3. **Your AI connects in two minutes and gives good answers.** The other half
   of the thesis.
   - Claude and ChatGPT both connect, sign in and call every tool.
   - An evals suite of 25 lifter questions (progress, off days, a new block)
     runs against the seeded lifter, and every answer quotes Topset's numbers
     and follows the server instructions.
   - MCP reads p95 at most 300 ms and writes 500 ms on Railway, measured.
   - Needs Connor: the ChatGPT connect test on a computer, and the Supabase
     test athlete (Milestone 2).
4. **Today is App Store feature-ready.** Thumb stack built, the AI card's
   findings stack, every early and sparse state, widgets on Home.
   - Usable Home within 600 ms of a cold launch; first frame within 400 ms.
   - Covers: Home as a training journal, Home Apple critique fixes.
5. **History and progress are App Store feature-ready.** Lifts pages (B), one
   Health-style chart, records per lift, recap.
   - Touch and hold any chart point reads out like Health and Stocks.
   - Needs Connor: OK the History canvas once B is drawn in full.
6. **Programs are App Store feature-ready.** Build, review changes, change
   log, set or any days, Ask your AI.
   - Make a 4-day program by hand in at most the taps Hevy needs.
   - Needs Connor: OK the Programs canvas.
7. **Ten outside lifters trust it for a month.** Beta on TestFlight.
   - Crash-free sessions at least 99.5% in Sentry; zero lost sets across
     every lifter; sync push p95 at most 150 ms.
   - Feedback from You › Send feedback is read and answered weekly.
   - Needs Connor: Sentry setup, invite the testers, privacy policy.
   - Covers: Crash reports, Milestone 5 testers.
8. **Topset feels at home across Apple's devices.** Watch app, Lock Screen,
   widgets, Siri and Shortcuts, Control Center, Action button.
   - Each meets the bar for its surface; the five watch budgets hold.
   - Needs Connor: log a workout from his Watch.
   - Covers: Apple Watch app, App Shortcuts, Notifications.
9. **The App Store page is ready to submit.** Product page, screenshots and
   preview video drawn on the canvas, privacy and accessibility labels,
   review guidelines checked line by line, in-app events planned.
   - Drafted 17 Dec: page copy, six screenshots, App Privacy and age rating
     answers, review notes, privacy policy and Help page; guidelines checked.
   - Submitted 18 Dec (1.0, build 568.1) and pulled 24 Dec until launch; what's
     left is under Waiting on Connor › App Review.

## Pass App Review

Apple's App Review Guidelines and the iOS 26 rules checked against the app
on 18 Dec (thread "Apple release to-do"); Connor said to do them all.
Already fine: built with Xcode 26 for iOS 26 (Apple's floor since 28 April
2026), works without an account, account deletion in the app ends Sign in
with Apple, Apple's own sign-in button, privacy policy names each AI
company and what it gets, privacy manifest with Sentry's own, no tracking,
ads or purchases, Health data never used for ads, encryption answered,
Live Activities only for a running workout.

- [x] 🤖 **Ask in the app before any AI gets data** (guideline 5.1.2(i)).
      Before an AI app's steps, Topset shows once per app what it will see
      and which company makes it, with Allow and Don't allow.
- [x] 🤖 **Health purpose strings that name everything** (5.1.1(i), 5.1.3),
      and the Health screen lists body weight, waist and body fat both ways.
- [x] 🤖 **Permission screens always lead to the iOS prompt** (5.1.1(iv)):
      Health and Notifications have one Continue button, no Not now.
- [x] 🤖 **Version 1.0** in every target.
- [x] 🤖 **Widgets' privacy manifest** lists the diagnostic data Sentry
      sends from them, as the app's does.
- [x] 🤖 **Screenshots from the real app and an iPad**: a hand-started iOS
      run (Actions › iOS › Run workflow on main) saves the main screens on an
      iPad (`ipad/`) in its `screenshots` artifact. The App Store photos
      workflow prints the five App Store screenshots at 1206 × 2622 into its
      log: run it by hand, or add the `store` label to a pull request.
- [x] 🤖 **iPad checked** (18 Dec run): every main screen works in the
      iPhone window on iPad, nothing cut off.
- [x] 🤖 **Real App Store screenshots**: five from the app (Today, Workout,
      Lift, AI draft, History; 1320 × 2868, no alpha) in the project files
      under `app-store/screenshots-real/`, replacing the canvas-drawn set.
- [ ] 🤖 **New App Store screenshots** (since 23 Dec): the five on the store
      page show the app before its new look. Take them again with the App
      Store photos workflow once the look has settled.
- [x] 🤖 **App Review notes say where the AI consent is** (board 0.20).
- [ ] 🙋 **Icon Composer app icon** (not a rejection risk). The icon is one
      1024 PNG, so iOS 26 makes its own dark, tinted and clear looks. The
      Stack's three bars as layers in Icon Composer, which only runs on a
      Mac, let each look be drawn on purpose.
- [ ] 🙋 **Accessibility labels** in App Store Connect (optional, shown on the
      product page): once the Sweep's audit is clean, tick VoiceOver, Larger
      Text, Dark Interface, Sufficient Contrast and Reduced Motion.

## First users

**Waits for launch, about June 2027** (Connor, 24 Dec): this is stage 3 of the
Roadmap.

Getting Topset onto strangers' phones, one small step at a time (thread "Plan
how to get first users", 22 Dec). Nothing here is started: no account, video or
post exists yet, and each step begins when Connor says so. The parts are in
order; inside a part, each box is one sitting. **Done when 100 lifters Connor
doesn't know have each logged three workouts.**

What shapes the order, checked 22 Dec:

- **The app comes first.** 1.0 is submitted again at launch, and people who see a
  video before there is a page to install from are lost. Accounts, videos and
  drafts can be ready before approval; posts that ask for an install wait.
- **Conversations come before reach.** Hardy, a small workout app, went from
  about 10 to 15 sign-ups a day to 60 to 70 after its founder [answered Reddit
  threads](https://www.indiehackers.com/product/hardy-app/weve-reached-5000-users-and-increased-our-daily-signups-by-5x-probably-due-to-me-posting-comments-on-reddit--NQFF6tCN0lpAyuH80ps)
  where someone had asked for what it does, saying they made it. Another solo
  developer's launch posts in fitness subreddits were [removed at
  once](https://www.producthunt.com/p/undefined/i-built-a-free-fitness-app-solo-with-zero-budget-here-s-what-i-learned-2).
- **Lifters bring lifters.** Hevy credits [word of mouth, the stores' own
  ranking and its social
  side](https://www.revenuecat.com/blog/growth/guillem-ros-hevy-podcast.md) for
  its growth, with almost no ads. Topset's shared workouts, recaps and Friends
  are part of this plan, and paid ads are not.
- **Daily posts must each say something different.** YouTube won't pay for
  videos that look [made from a
  template](https://support.google.com/youtube/answer/1311392?hl=en), and
  TikTok wants a label on [realistic AI images, sound or
  video](https://support.tiktok.com/en/using-tiktok/creating-videos/ai-generated-content).
  Real screens of the app and a real gym avoid both problems.
- **Connor or a scheduler presses Post.** TikTok's rules turn down [a tool that
  uploads only to your own
  accounts](https://developers.tiktok.com/doc/content-sharing-guidelines), so
  agents write and render, and posts go out through each app's own scheduler.

### 1. Decide what to say

Connor's picks (22 Dec): the camera shows **hands, the bar and the phone**, with
captions and no face. On price, posts say **"Free while it's new"**, and
everyone who joins before Topset Pro launches gets three months of Pro free. Never
"free forever".

- [ ] 🤖 One page on the canvas: who Topset is for first, the one sentence that
      says why to switch, three proofs a video can show, and what never to
      claim. Start from the [marketing
      reviewer](https://claude.ai/artifact/WQ3aePJJmxBfbciGz3SdGN): lifters who
      already log in Notes, a spreadsheet or another app come first, the line
      is "Log the set. Know what's next.", and AI is a reason to share it,
      never a requirement.
- [ ] 🙋 OK that page.

### 2. Somewhere to send people

- [x] 🤖 Fix the App Store page before sending anyone to it (22 Dec): five
      screenshots with one short line each, showing a set logged and a good
      week, and the subtitle "Log the set. Know what's next."
- [ ] 🙋 Upload them in App Store Connect with the first update: the five
      images in the project files under `app-store/captioned/`, in order, and
      the subtitle under App Information.
- [ ] 🤖 Design a home page for `gettopset.app` on the canvas: the one sentence,
      a short clip of logging a set, three screens, and the App Store button.
      The API serves Help, Privacy and the AI guide today, but no home page.
- [ ] 🤖 Build it, with the title, description and preview image that show when
      the link is pasted into a post or a message.
- [ ] 🤖 Put the App Store button on the friend invite page (`/f/*`) too.
- [ ] 🤖 Ask for a rating with Apple's own prompt, after a good workout and
      never during one. The app doesn't ask today.
- [ ] 🙋 Submit 1.0 to App Review again with the newest build and the
      screenshots in the project files under `app-store/captioned/`. Under App
      Store Version Release pick Manually release this version, so you choose
      the day.

### 3. Ten lifters you know

- [ ] 🙋 List ten people who lift, and text each one yourself with the link.
- [ ] 🙋 Watch two of them set up Topset without helping, and note where they
      stop.
- [ ] 🤖 Fix what stopped them before anyone else is invited.
- [ ] 🙋 Ask the ones still logging after two weeks for an App Store rating and
      one friend's name.

### 4. Claim the names

One sitting. Use support@gettopset.app and turn on two-factor sign-in for each.

- [ ] 🤖 Check which handle is free everywhere (`gettopset` first, to match the
      domain), and draw the profile picture, banner and bio for each.
- [ ] 🙋 Create TikTok, Instagram and YouTube with that handle.
- [ ] 🙋 Create r/gettopset (or the free name nearest it) from your own Reddit
      account.
- [ ] 🤖 Write the subreddit's rules, welcome post and first three threads:
      what's new, what should come next, and show your program. It is a home
      for people who already use Topset, so expect it to be quiet at first.

TikTok gets the attention; Instagram and YouTube reuse its clips. X, Threads
and a Discord wait.

### 5. The first ten videos

Ideas and formats come from "Coming up with content" in the
[marketing reviewer](https://claude.ai/artifact/WQ3aePJJmxBfbciGz3SdGN).

Vertical, 15 to 30 seconds, captions on, the app on screen in the first two
seconds. Each is made for TikTok, then the cover, caption and safe areas are
refitted for Reels and Shorts. The marketing reviewer checks every one before
it goes out, and none shows a real lifter's training without their written yes.

- [ ] 🤖 A script and storyboard for ten, each about one thing. Starting list:
      log a set in one tap, what to lift next and why, log from the Lock
      Screen, bring your history from Strong or Hevy, ask Claude why your bench
      stalled, make today lighter after bad sleep, a stalled lift explained, a
      workout with no signal, the month recap, and why Connor built it. Each
      shows only what the App Store version already does.
- [ ] 🤖 Make one finished video from real app screens, with demo data and
      motion graphics. Connor's taste gets settled on one, not ten.
- [ ] 🙋 Say what to change on that one.
- [ ] 🙋 Film ten minutes of gym footage: hands, bar and phone. One session
      covers all ten videos.
- [ ] 🤖 Make the other nine in the agreed style.
- [ ] 🤖 A 60 to 90 second explainer for YouTube and the home page, and a 15 to
      30 second App Store preview video cut from app footage only.

### 6. Two weeks of a post a day

Starts once 1.0 is out and part 2 is done. A trial, so it is clear what a post
costs and what works before it becomes routine.

- [ ] 🙋 Make one App Store [campaign
      link](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/)
      per channel (TikTok, Instagram, YouTube, Reddit, directories). App Store
      Connect offers them only once the app has analytics, and shows a
      channel's numbers after five people install from it.
- [ ] 🤖 A 14-day calendar, mixing the ten videos with four short posts that
      help someone train even if they never install.
- [ ] 🙋 Schedule week one in one sitting, then week two. Note how long each
      took: if a post a day can't be kept up for eight weeks, three to five
      good ones a week is the fallback.
- [ ] 🙋 Answer every comment within a day. Ten minutes.
- [ ] 🤖 At the end, rank the 14 by how long people watched and the App Store
      visits and installs that day, and name the two kinds worth repeating.

### 7. Reddit and communities, by hand

Starts alongside part 4, because an account needs history before it can mention
an app.

- [ ] 🙋 Spend two to four weeks answering lifting questions from your own
      account, with no link.
- [ ] 🤖 List the communities where Topset fits (lifting, iPhone apps, Claude
      and ChatGPT, people who build apps), with each one's current rule on
      posting your own app and the day it allows it. Read each rule on the day,
      since they change; r/Fitness wants its moderators asked first.
- [ ] 🤖 Each week, find up to five threads asking for something Topset does and
      draft an answer that helps even if nobody installs.
- [ ] 🙋 Post the ones you'd say yourself, always saying you made the app.
- [ ] 🤖 Draft one launch post for each community that allows it, each written
      for that community.

### 8. Launch week

Once the ten lifters are still logging and nothing big is broken.

- [ ] 🤖 Write Apple's featuring nomination. Apple asks for [at least two weeks'
      notice, and up to three
      months](https://developer.apple.com/app-store/getting-featured) for a
      wider chance, so pick the launch week from this date.
- [ ] 🙋 Send it in App Store Connect › Featuring.
- [ ] 🙋 Submit to Claude's and ChatGPT's directories (next section). The people
      browsing them already have an AI.
- [ ] 🤖 Draft the Product Hunt page, a Show HN post about the AI connection,
      and a short email to ten small lifting channels and newsletters.
- [ ] 🙋 Post and send them across one week, and stay around to reply.

### 9. Know what worked

- [ ] 🤖 A Monday summary in one thread: installs by channel, lifters who logged
      a first workout, a third, and one in their fourth week (counts only, from
      what the server already has), and the best post.
- [ ] 🤖 Before any post takes off, check the sign-in email limit (30 an hour)
      and Railway's hard limit against 1,000 new lifters in a day. Both stop
      people at the door.

### 10. Make it a routine

Only after part 6 says which posts work.

- [ ] 🤖 Every Sunday, draft the week's posts: mostly lifting tips from Topset's
      training rules, then one feature explained and one on what the latest App
      Store update added.
- [ ] 🙋 Approve and schedule them in one sitting. If a week has fewer than
      seven good ones, post fewer.
- [ ] 🤖 Share what's new on r/gettopset with each App Store update.
- [ ] 🤖 Once a month, stop what brought no installs and do more of what did.

## Listed in Claude's and ChatGPT's directories

So a lifter finds and connects Topset from inside their own AI, not by
pasting an address (thread "List Topset in Claude and ChatGPT directories",
19 Dec). Claude lists it at
[claude.ai/directory/manage](https://claude.ai/directory/manage) once an
automatic policy scan passes; ChatGPT reviews by hand and Connor publishes
after approval. The listing text, review cases and reviewer steps for both
are in the project files under `ai-directories/`. **Done when Topset shows
up in both directories and connects from there.**

What both require, checked 19 Dec: every tool with a title and every hint
set, destructive for any write that replaces, cancels or undoes something;
OAuth sign-in; a public guide, privacy policy and support contact; a
populated reviewer account that signs in without an emailed code. ChatGPT
also wants a verified publisher, a domain check token, five positive and
three negative test cases and a video. Neither lets a plugin sell or
promote a subscription (see Topset Pro).

- [x] 🤖 Every hint explicit; eight writes marked destructive (proposals,
      save_report, withdraw, undo, update and resolve a Home finding).
- [x] 🤖 Public guide at [mcp.gettopset.app/ai](https://mcp.gettopset.app/ai):
      connect steps, what you allow, every tool by title, things to ask.
- [x] 🤖 Reviewers' account review@gettopset.app: week 7 of a program in
      kilograms with a stalled bench, seeded by "Seed demo lifters", and the only account the consent page
      signs in with a password.
- [x] 🤖 ChatGPT's domain check served at
      `/.well-known/openai-apps-challenge` from `OPENAI_APPS_CHALLENGE`.

Connor's steps, in order, whenever he's ready (he'll pick this up later,
20 Dec):

- [ ] 🙋 **Pick a password** of 12 or more characters for review@ and save
      it in your password manager as "Topset review@gettopset.app".
- [ ] 🙋 **Add it to GitHub**: topset › Settings › Secrets and variables ›
      Actions › New repository secret, name `REVIEW_PASSWORD`, the password
      on one line, Add secret.
- [ ] 🙋 **Seed the account**: Actions › Seed demo lifters › Run workflow ›
      Run workflow, and wait for the green tick (about 2 minutes).
- [ ] 🙋 **Connect it in Claude**: claude.ai › Customize › Connectors › Add
      custom connector, name Topset, address `https://mcp.gettopset.app/v1`,
      Connect. On the Topset page type `review@gettopset.app`, enter the
      password in the box that appears, tick every box (Apple Health too)
      and Connect.
- [ ] 🙋 **Try five asks in Claude**, one at a time, approving each tool:
      "How did my training go last week?", "Why has my bench press
      stalled?", "I slept badly. Make today's workout lighter.", "Build me a
      4-day upper/lower program for 8 weeks starting Monday.", "Log a hotel
      workout: 3×15 push-ups and 3×10 goblet squats with a 20 kg dumbbell."
- [ ] 🙋 **Submit to Claude**: claude.ai/directory/manage › Submit new › MCP
      connector. Copy each step's fields from `ai-directories/claude.md` in
      the project files (same order as the form), upload
      `ai-directories/icon-512.png` as the icon, and put the password where
      Test & launch asks. The status shows on that page.
- [ ] 🙋 **Verify yourself for ChatGPT**: platform.openai.com › Settings ›
      Organization › Verification, as an individual (can take a day).
- [ ] 🙋 **Record ChatGPT doing the five asks** as review@, upload it
      unlisted (YouTube or Loom), and give a thread the link.
- [ ] 🤖 Put the video link in
      `ai-directories/chatgpt/topset-plugin/plugin.json` and rebuild
      `topset-plugin.zip`.
- [ ] 🙋 **Submit to ChatGPT** following `ai-directories/chatgpt.md`: upload
      the zip on the Plugins page, put the domain token it shows in Railway
      as `OPENAI_APPS_CHALLENGE`, connect as review@, fill Review details,
      submit, and Publish once approved.

## Topset Pro: one plan, everything included

Connor's picks (21 Dec): one plan with everything in it, **$4.99 a month or
$29.99 a year**, with a **one-week free trial** for new subscribers. There is
no free tier and nothing is sold on its own: logging, progression, History,
export, Friends and the AI connection are all in the plan, for lifters with
an AI and without one. After the trial, a lifter without the plan can't use
the app; the only ways in for free are Connor's invites (next section) and
referral months. Researched 18 Dec (thread "Plan subscriptions, referrals
and friends").

What the rules say:

- **Apple's in-app purchase is required** for the plan, the AI connection
  included (3.1.1). Because the AI connection is used outside the app, the
  plan may also be sold on the web, as long as it is sold in the app too
  (3.1.3(b)). In the US the app may link to a web checkout (since May 2025);
  the appeals court said in December 2025 that Apple may charge some fee on
  those sales, and no rate is set yet. Web checkout waits until that is
  settled.
- **A paid-only app is allowed.** Apple accepts an app that asks for a
  subscription before use, as long as the paywall meets 3.1.2: the price
  and renewal period stand out more than the trial, the trial says what it
  turns into, and Restore Purchases, Terms and Privacy are on it.
- **Some things stay open without the plan.** Sign in, Subscribe, Restore
  Purchases and Delete account must work for anyone (5.1.1(v) requires
  account deletion in the app). Export stays open too (Connor, 21 Dec),
  so a lifter can always take their own data once a plan lapses.
- **App Review needs a way in.** The review account gets a free grant, so
  reviewers see the full app; the notes say so.
- **Inside ChatGPT, Topset can't sell or promote the plan** (plugin
  guidelines 5.3): a tool may say a Topset plan is needed and link an
  information page, never a checkout or upgrade pitch. Claude's directory
  policy applies the same care.
- **Working without AI is unchanged.** The plan is the whole app; a lifter
  who never connects an AI gets every screen and feature.
- **Rivals' prices** (checked Sep 2026): Hevy Pro $2.99 a month or $23.99 a
  year; Strong Pro $4.99 or $29.99; Fitbod $15.99 or $95.99.
- **Apple's cut**: 15% from day one in the Small Business Program (under $1M
  a year in proceeds), otherwise 30% in a subscriber's first year and 15%
  after. A plan must run at least 7 days and work on all the lifter's
  devices (3.1.2(a)).
- **Charging needs EU trader status** under the Digital Services Act:
  Topset is a non-trader today, and a trader's address and phone show on the
  App Store page in the EU.

- [ ] 🤖 **Plan Topset Pro.** One plan for the whole app, prices, how the
      phone and server agree on who has the plan, what stays open without
      it, and Apple's official `@apple/app-store-server-library` (a new
      dependency) against RevenueCat. Recommended: StoreKit 2 on the phone
      and Apple's library on the server, because Topset already has a
      server that must know who has the plan (the AI connection runs
      there), and a third party would add a revenue cut and another copy of
      every purchase.
- [ ] 🙋 **App Store Connect**: Paid Apps agreement, bank and tax forms,
      enrol in the Small Business Program, switch to EU trader, then create
      the subscription group, the two plans ($4.99 monthly, $29.99 yearly)
      and a one-week free trial for new subscribers. Turn on Family Sharing
      for both plans.
- [ ] 🤖 **Server entitlement.** One answer to "does this lifter have the
      plan, and until when": an active Apple subscription, a trial, or a
      free grant (next section). The purchase carries the athlete id as its
      `appAccountToken`; App Store Server Notifications V2 land on a new API
      route that checks Apple's signature, and a daily job asks the App
      Store Server API about any subscription whose renewal passed. Logs
      say status and counts only, never transaction ids.
- [ ] 🤖 **On the phone.** StoreKit 2's `Transaction.currentEntitlements`
      decides on the phone, offline and instantly, and syncs up like any
      other write. Works without a Topset account: a lifter can start the
      trial before signing in, and it links to their account once they do.
- [ ] 🤖 **Paywall that meets 3.1.2**, designed on the canvas first: what
      Topset does in a few lines, both prices with their renewal period
      before Subscribe, the trial terms, Restore Purchases, Terms and Privacy
      links, and a way to sign in for invited lifters. Apple's
      `SubscriptionStoreView` covers most of it natively. A Terms of Use
      link on the App Store page.
- [ ] 🤖 **You › Topset Pro**: the plan, renewal date, Manage (Apple's own
      sheet), Restore, and Redeem a code (Apple's own offer code sheet).
- [ ] 🤖 **The AI connection checks the plan**: a lifter without it can
      still sign in from their AI, and every tool answers with one plain
      line that a Topset plan is needed and where to start it, never an
      error code.
- [ ] 🤖 **Privacy**: App Privacy gains Purchases (linked to the lifter),
      and the privacy policy says what Apple shares about a purchase.
- [ ] 🤖 **Tests**: StoreKit testing in Xcode for buy, trial, renew, lapse,
      refund and restore; API tests for every notification type Apple sends.

## Free access for people Connor invites

Connor gives the plan free to people he chooses (21 Dec: "I need a way to
invite people who don't have to pay"). Two ways, used for different people:

- **A free grant, for friends, family, testers and App Review.** Connor
  tells his own AI "give Sam free Pro until June" (or "for good"), and a
  developer-only MCP tool, gated like `list_feedback` by
  `DEVELOPER_ATHLETE_IDS`, writes a grant: the athlete (found by their
  sign-in email), an end date or none, and a reason from a fixed list.
  Someone not yet on Topset is invited by email: the grant waits for that
  email to sign in. The lifter signs in, skips the paywall and sees "Pro,
  on the house" in You › Topset Pro with no Subscribe button. Nothing is
  typed into the app to unlock it, which is what 3.1.1 forbids ("its own
  mechanisms ... license keys, QR codes"), so App Review sees a lifter whose
  account already has the plan. No Apple ID, card or renewal involved, and
  Connor can end it any time.
- **Apple offer codes, for strangers and promotions.** Up to 1 million
  redemptions an app a quarter. One-time-use codes expire within six
  months; custom codes (like LIFTFREE) can run with no end date and a
  redemption cap. Redeemed in the App Store or in Topset's Redeem a code
  sheet. They are a real subscription at a free price, so they renew into
  paid unless the lifter cancels, which is wrong for "free for good".

- [ ] 🤖 Grants table and migration (grants by athlete or by an invited
      email), read by the server entitlement above.
- [ ] 🤖 On the day Pro launches, a three-month grant for every lifter who joined
      before it (Connor, 22 Dec; the promise the launch posts make), including
      a way in for lifters who never made an account.
- [ ] 🤖 Developer-only MCP tools `grant_pro`, `end_pro_grant` and
      `list_pro_grants`, with a reason the lifter never sees.
- [ ] 🤖 You › Topset Pro shows the grant and its end date; a week before it
      ends, one line says how to keep the plan.
- [ ] 🙋 A custom offer code for each campaign, in App Store Connect.

## Referral codes

Every lifter gets a link to share; when a friend joins through it, both get
a free month (Connor, 21 Dec). App Review rejects referral codes that unlock
features by themselves (3.1.1; Apple's developer forums show an app rejected
for exactly this), so the reward always goes through Apple: the referral
only records who invited whom, and the free time is an Apple offer code.

- **The link**: `gettopset.app/r/<code>`, sent from the share sheet. It opens
  Topset if it is installed and the App Store if not. Apple passes nothing
  through an install, so a new lifter confirms "Invited by Sam?" in setup,
  or types Sam's code; either way it only records the invite.
- **The reward**: the friend gets their first month free (an offer code for
  new subscribers, shown right after the invite is recorded, in place of
  the one-week trial); once the friend's first paid month renews, the
  inviter gets a month free (a one-time-use code for existing subscribers,
  applied at their next renewal, or a grant if they have no plan). At most
  12 free months a year per lifter. One-time-use codes are made in batches
  through the App Store Connect API key Topset already has for TestFlight.
- Before the plan exists, the same link adds the inviter as a friend (next
  section), which is reason enough to share it.

- [ ] 🤖 Referral codes and invites tables; `gettopset.app/r/` added to the
      universal links.
- [ ] 🤖 "Invite a friend" in You with the share sheet; "Invited by" in
      setup, with typing a code as the fallback.
- [ ] 🤖 Rewards: friend's code on invite, inviter's code on the first
      renewal notification, the yearly cap, and You › Topset Pro listing
      what each invite earned.
- [ ] 🤖 Logs count invites, joins and rewards; never codes or who invited
      whom.

## Runs and running clubs

Connor picked A · Log a run + Apple Health and A · a club is its own named
group (20 Dec; canvas Workout page "Runs", Friends page "Running clubs and
miles challenges"). Later on 20 Dec Connor asked for runs tracked live from
Programs (LT.0 to LT.3) and every club state (CB.1 to CB.8, GO.A).

- [x] Track a run or walk live from Programs: GPS distance, mile time now,
      heart rate with zones, Splits and Map pages (LT.0, LT.0b).
- [x] The run on the Lock Screen and Dynamic Island while it runs, with Pause
      and Resume.
- [x] Keep a run in progress across the app being closed or crashing.
- [x] A spoken split each mile, over your music, with a switch in You › Sounds
      and haptics.
- [x] Every running club state: invites you can read at a glance, each
      member's miles and last run, delete, rename, clubs that close when
      nobody runs (CB.1 to CB.8), and the goal sheet (GO.A).
- [ ] Runs from Strava and other apps through Apple Health in the background,
      the same run from two apps counted once (RI.A).

- [x] Log a run from Today, runs from Apple Health with heart rate and
      splits, the Running page (mile time, records) and a run's page, run
      detail in sync and `get_sessions`.
- [x] Running club: its own named group, up to 30 members, a monthly miles
      goal (RC.1).
- [x] Weekly miles duel, with an optional "Even it out" (MI.1).
- [x] Monthly miles goal together, no ranking (MI.2).
- [x] Ran with a friend: add who you ran with after a run; they confirm
      (RT.1).

## Friends

Friends on Today (the Friends tab left in PR 470, 21 Dec): who did their
plan this week, named levels on squat, bench and deadlift, friends'
workouts, challenges and a share card.
Design: the canvas Friends page. Decision: [RFC 0030](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0030-friends.md)
(Connor said build, 19 Dec). Friends are part of the one Topset Pro plan like
everything else (Connor, 21 Dec).

- [x] 🤖 Lift levels: DOTS points, masters multiplier from 40, thresholds
      and "next level at" in `packages/training` with `lift-levels.json`,
      and the Swift port running the same fixture.
- [x] 🤖 The new Friends (Connor chose Build it, 23 Dec; canvas boards FR).
      Built: the week's bar and trail on one Today card and one Friends
      screen, the trail full screen, the full bar's page, and races on workouts or on walks and
      runs in place of the eight challenge kinds.
- [x] 🤖 API: friend links, friendships, blocks, reports and the
      four What friends see switches; routes to add, remove, block, report,
      and read the Friends tab and a friend's page; every read
      filtered by the friend's switches; tests for non-friends and blocks.
- [x] 🤖 Lint: no MCP tool imports the friends services (`no-restricted-imports` on `src/mcp/`).
- [x] 🤖 Universal link `/f/*` and its page ("Add Sam as a friend?").
- [ ] 🤖 The `/f/*` page gets an App Store button once Topset is on the App
      Store. Until then Safari's own bar appears by itself on that day.
- [x] 🤖 Friend link preview and page, and friends' profile photos with a
      Show to friends switch (23 Dec).
- [ ] 🤖 Levels on the server keep the level shown last time (the 1% up,
      3% down hold) once the app stores it.
- [x] 🤖 App: `Friends` target; the tab appears with the first friend (This week, Strength, Latest); Add
      friends (QR + link), a friend's page with ⋯ (Remove, Block, Report),
      You › Friends switches, empty states.
- [x] 🤖 Challenges on the server: week, lift duel, weekly league and goal
      together; scoring in `packages/training` with duel pace by level;
      invites, accept, decline, pause, leave; results stored once due;
      past challenges, trophies and the record on a friend's page.
- [x] 🤖 Challenges in the app: the Challenge sheet on a friend's page,
      invites and running challenges on the Friends tab, the result screen,
      Past challenges, the trophy case and the record on a friend's page.
- [x] 🤖 Share a workout or its biggest PR as a picture: square or story, white
      or black, Show weights. Only workouts and PRs are shared, and only the picture goes.
- [x] 🤖 Friends' last three months in dots, their workouts and each workout's
      lifts, in place of the month recap row on Friends (25 Dec).
- [x] 🤖 Month recap from History: days against the month
      before, workouts, sets, new bests, lifts that moved; Friends in the month
      with three awards (`GET /v1/friends/month`).
- [x] 🤖 Challenges explain themselves the first time: a Challenges section
      on the tab (running above This week, an explainer below it before the
      first game), a start sheet with one line of rules per kind, How it works
      once per kind with ⓘ always, one row shape (Needs you, Running,
      Waiting), and a card for the first friend.
- [ ] 🤖 Share a PR from a lift page; the over-a-photo size.
- [ ] 🤖 Privacy policy and App Privacy say what friends can see; App
      Review notes say how to report and block.
- [ ] 🤖 Logs count friends added, challenges and reports; never
      names or ids.
- [x] 🤖 Cheers are gone (Connor, 24 Dec: "cheers are useless"). The server
      still answers the app from before as done and keeps nothing.
- [ ] 🤖 Drop the cheer routes, the two retired fields and the `cheers` table
      once no phone runs a version that sends them.

## Coaching that learns you

Topset coaches each lifter as an individual: each lift at its own pace,
ratings corrected, the first set setting the day, stall fixes by cause, sets
per muscle that adapt, blocks with a purpose, swaps that keep the stimulus, a
fit check on every program and a reason behind every number
([RFC 0028](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0028-coaching-that-learns-each-lifter.md)). Connor picked
**B · Block check-in** (16 Dec): loads move on their own, program changes
wait for one check-in per block. **Done when a simulated lifter of any kind
gets targets at their own pace, every program shows a fit check, the end of a
block opens a check-in, and Claude reads the same lifter model over MCP.**

- [x] 🤖 Lifter model in `packages/training` and the Swift port: per-lift pace
      (median of pairwise slopes, priors by experience and lift kind), shared
      fixtures, perf budget 40 lifts a year at most 10 ms.
- [x] 🤖 Pace sets step size in `nextTarget` (two steps when the lift's pace
      covers both).
- [ ] 🤖 Simulation check that 4× different gain rates reach the same share
      of ceiling.
- [x] 🤖 One rating offset (±2 reps) from beaten ratings, reps past target and
      rep-outs, read by progression, the set-to-set rule and calibration.
- [x] 🤖 Today's reading carries across lifts: same-muscle lifts start 5%
      lighter after two light first sets; `top_backoff` back-offs from today's
      top set.
- [x] 🤖 Stall responses by cause inside a block: a run that got harder at
      the same load and reps drops on the first stall; kit steps, whole-body
      fatigue and next-block causes (sets, rep range, swap) were already
      covered or live in the block check-in.
- [x] 🤖 Simulation check on stall length ("long stall": over 9 workouts
      at one load with no rep gain and no change from Topset), budgeted at
      today's rate (0.9 a lifter over 100 lifters; up to 1.35 on 20-lifter
      seeds, so the budget is 1.6).
- [ ] 🤖 Bring "long stall" to 0. Today's causes: lateral raises and curls
      whose next dumbbell is a big step (building reps never earns it), the
      AI rule waiting on a weekly update, assisted lifts held until RPE 8, and
      the third-stall hold waiting for the block check-in's swap.
- [x] 🤖 Block check-in math (`blockReview`, Swift `NextBlock.review`): sets
      per muscle (keep, +2, −2 inside the bands), rep ranges by block purpose
      (Build, Heavy, Test by goal) and for lifts stalled 2 blocks at one range,
      swaps for lifts still stalled after a drop; each change with its edits.
- [ ] 🤖 Muscle response in the lifter model: a muscle that grew after more
      sets gets the next increase sooner.
- [ ] 🤖 Rep-out in the last week of a muscle-goal build block.
- [ ] 🤖 Simulation check: no muscle leaves its band; a flat muscle with effort
      to spare reaches its band's top within 5 blocks.
- [x] 🤖 Swap candidates ranked by muscle, pattern, long length, gym,
      constraints and history; first load through `LIFT_RATIOS`.
- [x] 🤖 Fit check (days, time, kit, constraints, volume, history) on every
      program draft, in `validate_program` and the app's program review.
- [ ] 🤖 Fit check names stalled lifts kept without a change, once stall
      responses by cause land (it counts lifts that start new today).
- [ ] 🤖 Structured reasons: up to 3 inputs per target, in Why this weight
      and `get_exercise_progress`.
- [ ] 🤖 App: block check-in (Home card at a block's last week, Next block
      screen with a switch per change, Start block), fit check card at the top
      of program review, pace line in Next time. Canvas CO.B and CO.1.
- [ ] 🤖 MCP: lifter model in reads, `topset://methodology` updated, AI may
      propose its own check-in.

## Smart progression, calibration and warm-ups

Every workout pushes the lifter from the first session, with or without an AI
([RFC 0023](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0023-training-methodology.md)). **Done when a lift you have
never logged starts light, the last warm-up asks how it felt, the first
working set lands near its RPE target, every target shows its reason, and
Claude reads the same rules over MCP.**

- [x] 🤖 Warm-up generator in `packages/training` and the Swift port: tiers,
      rounding, floor lifts, warm muscles, caps; shared fixtures (squat,
      bench, deadlift, isolation). The app's warm-up rows use it.
- [x] 🤖 One e1RM function both ways (estimate and load for reps @ RPE),
      with a lifter's reps-in-reserve bias.
- [x] 🤖 Calibration state per exercise, rebuilt from logged sets: prior
      chain (own history, related lift ratio, anchor ratio, bodyweight,
      floor), weighted update, related lifts moving with it, three states.
- [x] 🤖 First session math: light first load, last-warm-up RPE raises the
      first working set, set-to-set adjustment (`inSession.ts`).
- [x] 🤖 App uses it: on a lift still finding its weight, a rated last
      warm-up or working set moves the sets still to come, with the
      `because` line in a toast that offers Undo.
- [ ] 🤖 Optional capped rep-out and novice linear mode on barbell lifts.
- [x] 🤖 Progression reads effort: median of 2–3 sessions, ±4% per point
      at 2+ points off, reps first when the next step is over 10%, caps,
      rating tolerance until 4 near-failure sessions.
- [ ] 🤖 Lower-body machines keep one point of extra rating tolerance (needs
      the movement pattern in the progression input), and the app passes
      the lift's calibration state to `nextTarget`.
- [x] 🤖 Stalls, layoff discount, off-day offer from a heavy last warm-up
      (`stall.ts`, `sessionStart.ts`).
- [x] 🤖 The app applies `afterLayoff` when a program day starts (the
      exercise keeps the reason in `targetReason`) and offers
      `offDayOffer`'s lighter day after a heavy last warm-up (Go lighter).
- [x] 🤖 Early-deload offer when 2 or more lifts stall in the same week
      (summary + Home); show `targetReason` on the live workout's lift.
- [x] 🤖 `validate_program` warnings: over 10 sets per muscle in a session,
      a muscle with 6+ sets trained once a week, reps outside 5–30 (not for
      strength), RPE 10 on a barbell compound, no deload past 5 weeks.
- [x] 🤖 Block rules over a running program: RPE ramp across the block,
      adding a set a week per muscle (cap 20). A program opts in with
      `ramp`; get_program and the app's program day run the ramped week.
- [x] 🤖 Show that a program ramps: a line in the program header, review
      and editor, and a switch in the editor.
- [x] 🤖 MCP: `topset://methodology` resource; calibration in
      `get_exercise_progress`; `get_program`'s next targets read each lift's
      calibration; deload due in `get_training_summary`; instructions.
- [ ] 🤖 MCP after block rules: the weekly set ramp per muscle in
      `get_training_summary`, and the last `because` line in
      `get_exercise_progress` (today it is on `get_program`'s slots).
- [x] 🤖 App: calibration state on the exercise, RPE on the last warm-up
      of a lift still finding its weight, every target's reason line.
- [x] 🤖 Build it for me: a rule-based program from goal, experience, days,
      session length and gym, reviewed like any draft.
- [x] 🤖 Find my program takes its place: two questions, then one of six
      ready-made programs fitted to the lifter's days, gym and time (Connor
      picked A, 23 Dec).
- [x] 🤖 Canvas boards for the calibration states, warm-up RPE and Build it
      for me.
- [ ] 🙋 Log a lift you have never done and check the first working set
      landed near its target.

## Import from other apps

Bring history in from MacroFactor, Strong, Hevy and Fitbod with nothing to
answer: share the export once and it's in (Connor picked this on 25 Dec, with
screenshots for apps that have no export) ([RFC 0017](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0017-history-import.md)). **Done when a
MacroFactor export shared from MacroFactor is in History the next time Topset
opens.**

- [x] 🤖 Topset opens CSV files from the share sheet, from anywhere in the app.
- [x] 🤖 MacroFactor and Fitbod readers, with fixtures for every source.
- [x] 🤖 Unit read from kilogram-only loads or the lifter's own history.
- [x] 🤖 Exercise names matched in three bands, answers saved per app.
- [x] 🤖 Duplicates by date and sets, across apps.
- [x] 🤖 The share card reads the file and shows the lifter's own numbers.
- [x] 🤖 No review: workouts go straight into History with Undo, and unsure
      names wait there under Names to check.
- [x] 🤖 Screenshots or photos for any app with no export, read on the phone.
- [x] 🤖 Write the import on a background model actor.
- [ ] 🤖 Perf budget for importing a multi-year file (main-thread time, no hang of
      250 ms or more), measured by `pnpm ios:perf`.
- [ ] 🤖 Per-app name mapping tables in `packages/catalog`, with each app's most
      logged names as fixtures.
- [x] 🤖 Undo also removes exercises only that import created.
- [ ] 🙋 Share a real MacroFactor export from your phone to check the reader.

## Progress reports

Your AI writes weekly check-ins and block reviews; Topset adds the figures
and the app draws them. Nothing is drawn inside the chat: the AI's reply is
its words, and the report lives in the app. **Done when a check-in saved from
Claude and one from ChatGPT both open in the app from their link.**

- [x] 🤖 `series` option on `get_training_summary`.
- [x] 🤖 `save_report` and `list_reports`, and the `block_review` note kind.
- [x] 🤖 Build `figures` on the server in the shape of
      `apps/api/src/services/reportFigureShape.ts`.
- [x] 🤖 Once `mcp.gettopset.app` is live, send an https link
      that opens the app instead of `topset://`. Links are
      `https://mcp.gettopset.app/open/<proposals|reports>/<id>`; the API
      serves the `apple-app-site-association` file for them and a page with
      an "Open in Topset" button, and the app reads them.
- [x] 🤖 The app claims `applinks:mcp.gettopset.app` (entitlements and
      `testflight.sh`), so an AI's link opens the app on the draft.
- [ ] 🙋 Turn on Associated Domains for the App ID `app.topset.Topset`
      (developer.apple.com › Identifiers), if a TestFlight build says the
      profile lacks it. Links tapped inside a chat app's own browser still
      open the page; its "Open in Topset" button opens the app.

## Quick edits from a day

Change a workout in a few seconds: yourself mid-workout, or by asking your
AI from the day itself. "I got zero sleep, today is an off day" should become
a dated change to today's session without Connor building it by hand. AI
edits stay reviewed drafts (auto-accept only for session adjustments, when
it is on). **Done when Connor taps Ask your AI on today's session, says he
slept badly, and accepts Claude's lighter session for that date in the app,
with the rest of the program unchanged.**

### Plan

- [ ] 🙋 Decide the three scopes an AI edit can have and how the app names
      them: this exercise today, today's session, or the program from now on.
      The first two are `propose_session_adjustment` (a dated
      `SessionOverride`, no new version), the last `propose_program_change`.
- [x] 🤖 Where the entry points sit: the workout's toolbar (today) and each
      lift's ⋯ menu (that lift), the long-press sheet on a program day's
      exercise, the day itself, and the program's More menu.

### Edit it yourself mid-workout

- [x] 🤖 From a lift's ⋯ menu during a workout: change today's sets, load
      or reps in the table, swap the lift, skip or remove it. A "This week
      only" change or your AI's accepted change to today now reaches the
      running workout at once: the sets left change, logged sets never do.
- [x] 🤖 The same lift from now on: swap it (Today only / From now on),
      change its sets, reps and weight, or remove it from the program. Each
      saves the next version at once, with Undo.

### Ask your AI from a day

- [x] 🤖 An "Ask your AI" button on an exercise, a day and the program that
      opens the lifter's connected AI with a prompt already typed, naming
      what to change and its scope: the date, `program_id`, `day_key`, the
      exercise id, and which tool fits. The lifter adds their own words
      ("zero sleep, keep it light") and sends; the prompt never sends by
      itself.
- [x] 🤖 Links that pre-fill a prompt, checked 12 Dec 2026 (none is a
      documented API; every link comes from `AIClient.askURL`, so a change
      is one edit; re-test before shipping):
  - ChatGPT: `https://chatgpt.com/?q=<prompt>` fills the composer when
    signed in (signed out on the web it sent at once) and opened the
    iPhone app.
  - Claude: `https://claude.ai/new?q=<prompt>` fills the composer and never
    sent by itself. `claude://claude.ai/new?q=` is documented for the
    desktop app (cut at about 14,000 characters) and opened the iPhone
    app in tests, but fails when the app is missing, so fall back to the
    https link.
  - Gemini: no prompt parameter; copy the prompt to the clipboard and open
    `https://gemini.google.com/app`, saying "Paste to ask".
  - Keep the encoded prompt under about 2,000 characters.
- [ ] 🙋 Test each link on your iPhone with the app installed and signed in:
      does it open the app, and is the prompt there?
- [x] 🙋 Keep the scope names "Adjust today", "Change this exercise" and
      "Change my program" (Connor, 21 Dec).
- [x] 🤖 One MCP prompt per scope ("Adjust today", "Change this exercise",
      "Change my program") taking the same arguments, so the link and the
      chat's own prompt menu say the same thing. They are `adjust_today`,
      `change_exercise` and `change_program`, each with `note`, `date`,
      `program_id`, `day_key` and `exercise_id`; the link's text should
      come from `apps/api/src/mcp/editPrompts.ts`.

### Off days

- [x] 🤖 Let a session adjustment cover a whole day: a lighter day is
      `scale_load` and `change_sets` with no `slot_key`; a rest day is the
      new `skip_day`, and `move_day` moves the session to a later date in
      the same week. Rest and moved days change when the plan expects
      sessions, so a rest day never counts as missed.
- [x] 🤖 Tell the AI in `instructions.ts` and the tool's description that
      "I slept badly", "I'm sick" or "off day" means a dated
      `propose_session_adjustment` for that day, with the lifter's words as
      its reason, never a program change. Read the sleep and HRV Topset
      has from Health first, when the lifter shares it.
- [x] 🤖 The program's week and Day screen show this week's changes: rest
      and moved days, swapped, lighter and skipped exercises, who made each
      change and its reason, with Undo on the day.
- [x] 🤖 Show the adjusted day as dated on Home and History too, with the
      reason ("Zero sleep, lighter day"), a moved day on its new date, and
      the AI can read it back from `get_sessions` too: Today's card says a
      day is off or moved and why, the next session passes over rest days,
      History rings days taken off and lists Changed days under the month,
      and `get_sessions` returns `adjusted` beside the sessions.
- [x] 🤖 A sweep case and an end-to-end test: an adjustment for today,
      accepted, changes today's session and leaves next week's targets
      alone.

## Crash reports

TestFlight builds send crashes, app hangs and out-of-memory kills to Sentry
with readable stack traces, so an agent can fix them from the report
([RFC 0015](rfc/0015-crash-reporting.md)). **Done when a deliberate crash in
a TestFlight build shows up in Sentry with Topset's file and line.**

- [x] 🤖 Start Sentry first at launch in release builds, with nothing about
      the lifter; upload debug symbols from the TestFlight workflow.
- [x] 🤖 Report runtime issues too: failures the app survives (saves,
      sync refusals, decoding), a trail of screens and sync runs, launch and
      frame tracing, and hangs from one second.
- [x] 🙋 Create the Sentry account and iOS project (free Developer plan), and
      add an organization token as the `SENTRY_AUTH_TOKEN` Actions secret.
- [x] 🤖 Put the project's DSN in `CrashReporting.swift` and its org and
      project in `testflight.sh`.
- [x] 🙋 Connect the Sentry connector in Claude, so threads can read issues.
- [x] 🤖 Send the API's errors and logs to Sentry too, no-op without
      `SENTRY_DSN`; lint and `check:repo` make new code log and report.
- [x] 🙋 Create the `topset-api` Sentry project (Node.js) and set its DSN as
      `SENTRY_DSN` on the Railway service, then press Deploy.
- [x] 🤖 Report the widget extension's crashes: the extension starts Sentry
      itself in release builds, crashes only (no hang tracking, which Sentry
      says misfires in widgets), with the app's DSN and environment.
- [x] 🤖 A way to crash a TestFlight build on purpose: About Topset › "Send
      a test crash" ends the app through Sentry. It shows only in TestFlight
      builds, so it stays for the next time reporting needs proving.
- [ ] 🙋 Prove it: on a TestFlight build, tap About Topset › Send a test
      crash, open Topset again, and check the issue in Sentry names
      `AboutScreen.swift` and its line (or connect the Sentry connector and
      ask a thread to check).
- [ ] 🤖 Measure Sentry's start against the 400 ms cold-launch budget on a
      release build; start it after the first frame if it breaks the budget.
      Each release launch now sends a `crash reporting started` log with
      `ms`, beside Sentry's own app-start trace; read them once a TestFlight
      build has been opened a few times.
- [x] 🤖 Tell TestFlight and App Store builds apart in the report's
      environment: StoreKit's `AppTransaction` says which, a moment after
      launch (`testflight`, `production`, or `development` from Xcode).
- [x] 🤖 The App Privacy answers for crash, performance and other diagnostic
      data were answered and published in App Store Connect on 18 Dec.

## Fast builds

Agents wait on CI after every push, so its time is the loop's time. Measured
on 11 and 12 Dec: the iOS check took 11 to 15 minutes (tests 5 to 8.5, of
which the tests themselves ran in about a second; app build 1.5 to 2;
screenshots 3 to 4, almost all of it a second cold simulator boot). Linux CI
took 2 to 3.5 minutes and the Claude review about 1. The TestFlight archive
takes 6 minutes when one is asked for, then Apple's processing 2 to 3
more, which no setting changes and which blocks nothing. After the first
pass (under Done) the iOS check takes about 10.5 to 11 minutes. **Done when an iOS
pull request's checks finish in under 5 minutes from a cold cache and under 3
when only a feature target changed, and Linux CI in under 2.**

### iOS check: next

- [x] 🤖 Stop booting a simulator for the iOS check (26 Dec). The boot in the
      background stopped the compile for over five minutes and then slowed
      it: about 20 minutes, against 3 to 7 for the same code with no boot. The
      tests run in a process of their own with no simulator up (`run_target`
      in `apps/ios/scripts/xcode.sh`). Tried and dropped: booting after the
      compile (3 to 5 minutes), turning the simulator's background apps off,
      building without debug information, and building optimized (12 minutes).
- [x] 🤖 Take the generated API types and client out of the app. 50,000 lines
      that only one test used sat in `Contracts` and `APIClient`, which nearly
      every module waits for: `Contracts` took 56 seconds to compile on Linux
      with them and 8 without. The types and their test now build on Linux
      only (`apps/ios/Packages/APITypes`).
- [x] 🤖 Tried the tests and the app build as two jobs side by side:
      compiling the tests took over 13 minutes beside the app build against
      4.6 alone, twice in a row, so they share one job again.
- [x] 🤖 Record the timing of the check with both of the above. Main on
      12 Dec: 9m19s (run 48945015073), 11m33s (48937406717) and 13m34s
      (48948579175). Tests compiled in 4 to 8 minutes of that, the app
      built in about 2, and restoring the two caches took 40 seconds to
      2.5 minutes.
- [x] 🤖 Build the app and the tests in one pass. A scheme in the app's
      project alone drops the package's test targets (its test file listed
      none), so `apps/ios/Topset.xcworkspace` holds the project and the
      package side by side, and there the Topset scheme builds the app, its
      extensions and all 16 test targets at once. The separate app build,
      which compiled every module a second time in 1.5 to 7 minutes, is gone.
- [x] 🤖 Save the package cache even when the run fails. It was saved only
      after a green run, a pull request can read only main's caches, and main
      was red through 13 Dec, so every run that day resolved the packages
      from scratch (2 to 4 minutes).
- [x] 🤖 Turn code coverage off for the tests: the package's own scheme
      instrumented every module, and nothing read the result.
- [x] 🤖 Record the iOS check's time on main with the three changes above.
      The last 10 green runs on main (16 Dec) took 8m45s to 20m07s for
      `build-and-test`, about 14.5 minutes in the middle: the busy night of
      merges queued them beside each other, so the next step is still the
      type-checking hot spots.
- [x] 🤖 Dropped the compilation cache. Over 38 runs on 12 Dec, unpacking
      its 300 to 400 MB took 4 seconds to 3 minutes, runs that restored it
      compiled the tests no faster (3.5 to 6 minutes either way), and each
      run's new copy pushed the 933 MB package cache out of the
      repository's 10 GB, which costs about 3 minutes of package resolution.
- [x] 🤖 Main uploads to TestFlight by itself when the app has changed
      (`.github/workflows/testflight-auto.yml`; Connor, 24 Dec), once for
      merges close together. It replaces uploads only on request, below.
- [x] 🤖 TestFlight uploads only on request: the `testflight` label on a
      pull request, Run workflow on any branch, or a release tag (Connor,
      12 Dec). Uploads after every pull request and main merge held up to
      four macOS runners at once, and the iOS check ran 15 to 24 minutes
      beside them against 7 to 11 alone.
- [x] 🤖 No screenshots in pull request runs (Connor, 12 Dec): labelled runs
      took 19 to 24 minutes. Running the iOS workflow by hand takes them,
      and the Sweep screenshots every screen nightly.
- [x] 🤖 Print `-showBuildTimingSummary` after the tests' and the app's
      builds in CI.
- [x] 🤖 Name the slowest function bodies: `scripts/xcode.sh slowest [ms]`
      builds TopsetKit from clean with the compiler's type-checking timers
      and prints the slowest bodies and expressions (needs a Mac).
- [ ] 🤖 Fix the worst type-checking hot spots it names.
- [x] 🤖 Test only what a change can affect: `scripts/swiftTests.ts` reads
      the target graph in `Package.swift` and the pull request's changed
      files, and CI passes `-only-testing` for the test targets that can see
      the change. Package.swift, the shared fixtures, the iOS scripts, the
      Xcode version or this workflow run every test; main always does.
- [x] 🤖 Checked pull requests after it: their logs say "testing only …",
      but `build-for-testing` still compiles every target (a run testing only
      DesignSystemTests compiled for 7 minutes), so the pick saves only the
      run. Most changes reach AppFeatureTests, which sees every target.
- [x] 🤖 Retry the iOS check when GitHub has no Mac for it
      (`.github/workflows/ios-retry.yml`). All ten of main's red iOS
      runs on 22 Dec were jobs GitHub dropped before they started.
- [x] 🤖 Retry a TestFlight upload the same way. All four uploads asked for
      on 24 Dec were dropped before they started.
- [x] 🤖 Measure where the time goes now (21 to 24 Dec): a push took 43
      minutes to go green in the middle, and 112 for the slowest tenth. The
      job itself was 26 of them (compile 17, tests 9), twice the time of
      14 Dec because the app has twice the Swift. The rest was waiting for a
      Mac, while photo sets used 96 Mac hours in two days against the
      builds' 66.
- [x] 🤖 Photo sets share two lanes across every pull request, so at most two
      Macs take photos and the rest build.
- [x] 🤖 Tried a compilation cache again (24 Dec), and took it out. The run
      that used it compiled in 14.6 minutes, against 15 to 22 without, but
      unpacking it took 6 more, on both runs that restored it. Most pull
      requests touch Store or Contracts, which every screen is compiled
      against, so little is left to reuse.
- [x] 🤖 The slowest test, 129 seconds of setup, now takes under 6.
- [ ] 🤖 Speed up the slowest tests, which each iOS run now lists at the end.
- [x] 🙋 Stay on the free `macos-26` runner (Connor, 21 Dec): no paid
      `macos-26-xlarge`. Faster checks come from the work above.

## Home as a training journal

Home is a summary like Apple's Health: this week's days lifted against
planned, Today with its lifts, Highlights Topset writes (your AI's findings
stack above them) and charts you pin, per
[RFC 0027](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0027-home-as-a-summary.md), which replaced RFC 0016's widget
grid; insights still follow [RFC 0016](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0016-home-and-insights.md).
**Done when you can pin, order and remove charts on Home, and an insight
your AI publishes from Claude shows in Highlights with numbers Topset
checked.**

- [ ] 🙋 Schedule the daily `home_check` prompt in your AI's app once the
      tools ship (RFC 0016 part 6), or run it in a chat where it can't be
      scheduled.
- [x] 🤖 Schema and API: `HomeLayout`, `HomeItem`, `Goal`, `Insight`,
      events and suppressions, with their tables, migrations and routes.
- [x] 🤖 MCP: `get_home_context`, `publish_insight`, `update_insight`,
      `resolve_insight`, the `topset://insight-templates` resource, the
      `home:write` scope and the number check; `save_report` updates the
      weekly check-in series.
- [x] 🤖 iPhone: Home layout with the Today card first, the ten built-in
      widgets (Calendar included) with starting widgets by stage, edit mode (drag, resize, stack, remove), the widget gallery and
      auto-add until the first edit.
- [x] 🤖 iPhone: the AI stack with insight kinds and one action row,
      insight detail, pin, dismiss and "show less",
      and the "Your AI on Home" settings with the cadences.
- [x] 🤖 iPhone: Home as a summary (RFC 0027): the week card on top,
      Today's lifts, Highlights, Pinned and Edit Pinned in place of the grid,
      gallery and edit mode.
- [ ] 🤖 Budgets and tests: usable Home within 600 ms with 20 items,
      `publish_insight` within 500 ms, as rows in `perf-budgets.json` with
      their tests.
- [x] 🤖 Canvas: replace the Home boards with the built design and remove the
      options section.

## Milestone 2: API and MCP server

No app yet. **Done when Claude, connected to `mcp.gettopset.app`, writes a
12-week program for Connor and reads it back.**

### Local Postgres

- [ ] 🙋 Install Docker Desktop on the Mac.
- [x] 🤖 Postgres 17 in Docker, `pnpm db:reset --seed week3`.

### Supabase project

See [RFC 0010](rfc/0010-third-party-services.md).

- [x] 🙋 Create a Supabase account and a project named `topset`, in the
      region the Railway service will use (West US, North California).
- [ ] 🙋 Put the database URL and keys in a local `.env` (never committed).
- [x] 🤖 `.env.example` listing every variable the API needs.
- [x] 🤖 Tables in a `topset` schema with row-level security on and no
      policies; a test that Supabase's data API returns nothing (run against
      local `anon` and `authenticated` roles).
- [x] 🤖 Connect through the session pooler with a small pool of our own.

### Auth spike

Prove sign-in works from real AI clients before building every tool.

- [x] 🤖 Supabase Auth as the OAuth 2.1 server: PKCE, scopes, rotating
      refresh tokens.
- [x] 🤖 Protected Resource Metadata, Topset's own consent page, and scopes
      stored per connection.
- [x] 🤖 The MCP server accepts only tokens issued to MCP clients.
- [x] 🤖 Set the API's address as Supabase's Site URL and add
      `<address>/oauth/consent**` to its Redirect URLs.
- [x] 🙋 Set `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and `PUBLIC_URL` in
      Railway and deploy.
- [x] 🙋 Set up an email sender for Supabase (Resend's free plan is enough),
      so sign-in emails carry a 6-digit code. Until then Supabase sends only
      a link, two an hour.
- [x] 🤖 Every read tool behind it, served from `mcp.gettopset.app` rather
      than a tunnel.
- [x] 🙋 Add it as a custom connector in Claude and sign in.
- [ ] 🙋 Do the same in ChatGPT, on chatgpt.com on a computer: Plugins › + ›
      Add custom MCP server, with OAuth. On Pro, ChatGPT gets read tools only;
      check which tools it lists.
- [ ] 🤖 If ChatGPT fails, switch to WorkOS AuthKit and update parts 4
      and 5 of RFC 0010. Claude signed in with Supabase Auth.

### Production probe

- [x] 🤖 A scheduled check that connects to `mcp.gettopset.app` as a test athlete
      and reads a program (`.github/workflows/probe.yml`, every three hours,
      `pnpm --filter @topset/api probe`). Without an account it checks the
      health check, the OAuth metadata and that MCP asks for sign-in.
- [x] 🤖 The same check calls the live Supabase data API with the public key
      and gets nothing back, and again as the signed-in test athlete.
- [x] 🙋 Make the test athlete: in Supabase › Authentication › Users, add a
      user with a password (Auto Confirm on), then add its email and
      password as the `PROBE_EMAIL` and `PROBE_PASSWORD` Actions secrets.

## Milestone 3: iPhone app v0

**Done when Connor logs a real workout on his phone and Claude sees it.**

### Screen sweep

The sweep and the perf tests run by hand on a Mac (`pnpm ios:sweep`,
`pnpm ios:perf`); CI no longer runs them.

- [x] 🤖 `pnpm ios:sweep`: every screen in light, dark and large text, with
      Apple's accessibility audit.
- [x] 🤖 `pnpm ios:perf`, measuring the iPhone rows of `perf-budgets.json`
      (`check:repo` requires a test for each once `TopsetUITests` exists).
- [x] 🤖 Visual baselines for DesignSystem components.
- [ ] 🤖 Fix what the first sweep finds (audit issues, runtime warnings),
      then run the sweep in the iOS check so it blocks merging.
- [ ] 🤖 Set the perf budgets from the first measured run where they were
      starting proposals, and give each tap handler its own signpost.

### App tooling for agents

- [x] 🤖 `pnpm ios:run --seed week3` and `pnpm ios:logs`.
- [x] 🤖 XcodeBuildMCP (now MobileBuildMCP) in `.mcp.json`, telemetry off.
- [x] 🤖 `pnpm new:feature Name` and `pnpm promote path Target`.
- [ ] 🙋 Decide where feature specs with numbered acceptance criteria live,
      so a check can trace each one to a test (RFC 0005, part 4). Specs live
      on the canvas today, where a check cannot read them.

### Milestone 3 check

- [ ] 🙋 Install the latest TestFlight build on your phone and log a real
      workout.
- [ ] 🙋 Ask Claude about it.

## Milestone 4: Health, Live Activity, widgets

**Done when a workout's rest timer shows on your Lock Screen and the finished
workout appears in Apple Health.** Readiness was dropped (12 Dec).

### Milestone 4 check

- [ ] 🙋 Check the Live Activity and the Health write-back on your phone;
      neither works in the Simulator.

## Milestone 5: Reports, import, export, TestFlight

### TestFlight

- [ ] 🤖 Tagged releases build and upload to TestFlight from CI: pushing
      `v0.2.0` uploads version 0.2.0 (built 12 Dec). Tick after the first tag
      uploads.
- [x] 🙋 Invite testers as App Store Connect users (Developer role, Topset
      only), so they get every build with no review: Justin and Zia invited
      17 Dec; Zia left the external Friends group.
- [ ] 🤖 Add Justin and Zia to the internal group "Me" once they accept
      their invites (they don't show in its picker until then).

## Notifications, the rest of the redesign

The Lock Screen, widgets and notifications redesign (canvas, Widgets and
notifications page) shipped its Lock Screen, widgets, Still running and weekly
summary parts. The end of a rest is no longer a notification: the Live
Activity sounds it (Lock Screen, "Rest on the Lock Screen"). **Done when every notification on the canvas's list
arrives as drawn.**

- [ ] 🤖 Training-day reminders name the day and its first set: "Upper B
      today", "Bench Press first: 185 × 8." Without a program they stay
      "Training day".
- [ ] 🤖 "Move Lower B to tomorrow?" at 8 PM on a planned day with nothing
      logged, once, with Move to tomorrow and Skip it.
- [ ] 🤖 Touch-and-hold actions: Finish and Keep going on Still running,
      Review and Reject on an AI's draft (never Accept).

## Close the gaps with big workout apps

What Strong, Hevy, MacroFactor Workouts, Fitbod and Apple Fitness ship that
Topset doesn't yet, checked against each app's App Store page on 13 Dec 2026
and ranked for Topset (Connor agreed the order, 13 Dec). Each section's
screens are drawn on the canvas and picked by Connor before its
code (Connor, 13 Dec). Every section works fully without an AI; where an AI gains something, it's a read in MCP, never
a new screen. Each screen change updates its canvas boards in the same work.
Left out on purpose: a social feed, licensed exercise videos, nutrition, and
any in-app AI coach.

### Apple Watch app

Strong, Hevy and Apple's own Workout app log on the Watch; MacroFactor is
building one. **Done when Connor logs a whole workout from his Watch with
the phone in his bag, and it lands on the phone and in Apple Health.**

- [x] 🤖 Design three options on the canvas Workout page, under "Options to
      pick: Apple Watch" (13 Dec): A one big next set, B the phone's table
      on the wrist, C no Watch app, only the Live Activity in the Smart
      Stack.
- [x] 🙋 Pick A, B or C on the canvas: A, one big next set (Connor,
      13 Dec; "we can always improve later"). The canvas keeps only A.
- [x] 🤖 RFC for the Watch app: [RFC 0021](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0021-apple-watch-app.md),
      accepted by Connor 13 Dec.
- [x] 🤖 `WatchSync` target (RFC 0021, parts 2 and 4): the copy, the
      commands and `apply`, tested on Linux, including commands delivered
      twice, out of order and missing.
- [x] 🤖 Phone side in `AppFeature`: send a copy after every workout write,
      apply commands through `WorkoutLog` by the rule in RFC 0021, part 2.
- [x] 🤖 `Watch` target and the watch app: the next-set screen (Crown,
      double tap), effort, rest ring, Add set / Skip lift / Undo last set /
      Finish, summary. Start asks the phone; logging keeps working with the
      phone out of range. No Pause: the rest timer is the only clock.
- [x] 🤖 Heart rate and calories from the Watch's workout session, saved to
      Apple Health once: the Watch saves the workout and the phone holds its
      own copy back for up to 30 minutes. Not mirrored to the phone live.
- [x] 🤖 Watch budgets in `perf-budgets.json` for a tap and for applying a
      command, tested on every run.
- [ ] 🤖 The three that need a Watch or its simulator: log a set to the rest
      on screen (50 ms), cold launch (600 ms), a phone change on the Watch
      (1 s).
- [x] 🤖 A complication that opens today's workout.
- [ ] 🤖 Watch screenshots for the App Store, which asks for them once a
      build has a Watch app.
- [ ] 🙋 Log a workout from the Watch, then check it on the phone and in
      Apple Health.

## Later

### More cardio

- [ ] 🤖 A weekly minutes goal. Cardio stays out of
      programs and workouts (Connor, 24 Dec).

Not planned: resistance, cadence or power from the bike, which need a
connection to each brand of bike, and calories, which are a rough guess.

### Xcode 27

The first TestFlight upload warned (ITMS-90725) that it was built with the
iOS 26.5 SDK. Apple usually requires the new SDK around April.

- [ ] 🤖 Move iOS builds to Xcode 27 and the iOS 27 SDK before Apple requires
      it: bump `.xcode-version`, `.swift-version` and the macOS runner
      together. GitHub's Xcode 27 runner image has been available since
      October 2026.

### Drop the "show last time" setting

The live workout no longer shows "Last time" on the set card, and its Settings
toggle is gone. Since 16 Dec the phone neither stores nor sends the setting;
the server still keeps `show_last_time` (default true) because app builds
from before then require it when they read settings.

- [x] 🤖 The phone and its `Preferences` drop it, and the contract gives it
      a default so a phone that leaves it out is accepted.
- [ ] 🤖 Once no tester runs a build from before 16 Dec: remove it from the
      Zod schema and `pnpm gen`, drop the column with a migration, and take
      it out of the API settings service, seeds and fixtures.

### Mutation testing

- [ ] 🤖 Pick the mutation-testing tool for `packages/training`
      (RFC 0005, part 6; Stryker runs with Vitest 5 if it skips its tsconfig
      step and runs in place), then `pnpm mutate`.

### Type coverage

- [ ] 🤖 Add `type-coverage` (RFC 0003, part 6) once it runs on TypeScript 7,
      which has no JavaScript compiler API yet. Until then the type-aware
      `no-unsafe-*` rules hold `any` at zero.

### Opening to other people

- [x] 🤖 Privacy policy: written 17 Dec; Connor's OK is under Waiting on
      Connor › App Review.
- [ ] 🤖 Public sign-up.
- [x] 🙋 Decide on billing: one Topset Pro plan, $4.99 a month or $29.99 a
      year (Connor, 21 Dec). See Topset Pro.

### Feedback replies

Lifters send feedback from You › Send feedback, and Connor's AI reads it with
`list_feedback`.

- [x] 🙋 Set `DEVELOPER_ATHLETE_IDS` on Railway to your own athlete id, so
      your AI's Topset connection lists feedback.
- [ ] 🙋 Decide whether lifters see a reply or a "thanks, read" state.

---

## Done

## The first 28 days

How often a beginner trains in the first 28 days was the best predictor of who
stays in a [study of 389,481 Fitbod
users](https://www.frontiersin.org/journals/sports-and-active-living/articles/10.3389/fspor.2026.1855668/full).

- [x] 🤖 After the first month, what changed since day one: Your first month
      on Today, then in History's calendar.
- [x] 🤖 Reminders at the time the lifter usually trains.
- [x] 🤖 After weeks off, the plan and the welcome ease back in, as the
      weights already do.

## All cardio, not only runs and walks

**Done when a spin class is as easy to track as a run.** Connor picked "Yours
first, everything below" on 24 Dec.

- [x] 🤖 One list of 18 kinds in `packages/training` and its Swift port. No
      kind counts as a hard set or a lifting day; all count as a day trained.
- [x] 🤖 Train › Cardio: your kinds first, everything else below. Track any
      of them live, or add a past one from its minutes.
- [x] 🤖 Every kind comes in from Apple Health, with or without a distance.
- [x] 🤖 History's Cardio page in time a week; runs and walks keep their miles.
- [x] 🤖 All cardio, a friend challenge on minutes; New challenge is in Lifting
      and Cardio.
- [x] 🤖 `get_sessions` gives cardio its minutes, heart rate zones and effort.
- [x] 🤖 A bike's, rower's, class's or swim's own page: a dot each time at its
      speed (500 m time, or time a week for a class), every one opening from its
      row. `log_session` keeps heart rate and effort.

## How to do each exercise

**Done when every catalog exercise has cues, tips and its muscles shown on
its Exercise screen.**

- [x] 🤖 One to four cues in the order of the rep, then one-line tips, for
      each catalog exercise, each from a coach's own work, in
      `packages/catalog/guides.json`.
- [x] 🤖 Shown on the Exercise screen and from the lift's ⋯ menu
      mid-workout, with the exercise's drawing.
- [x] 🤖 On the canvas Workout and History pages.

## Share a workout

**Done when the summary's Share sends an image of the workout to Messages.**

- [x] 🤖 Design the share image on the canvas: the lifts, top sets as
      `load × reps @ RPE` and new bests, blue and black.
- [x] 🤖 Share from the summary and from History as an image or text.

## Monthly and yearly recap

**Done when the first of the month shows last month's days, records and lifts
that moved.**

- [x] 🤖 Design the recap on the canvas: days, sets, new bests, lifts that
      moved most, days by week.
- [x] 🤖 Build it from the phone's own data, opened from Today in the first
      week of a month or year and from History any time.

## Goals and weekly check-ins

Every block has a goal on each main lift, written as a set (squat 260 × 5 by
the block's end), and every week ends in one check-in: how each goal is
going, next week's set, and up to three highlights with their next step. It
replaces Reports, the weekly summary and the block review
([RFC 0029](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0029-block-goals-and-weekly-check-ins.md)). Connor approved
the design on the canvas Programs page (18 Dec). **Done when a lifter with no
AI sets goals at a block's start, reads a check-in each Monday, changes sets
from it, and the last week's check-in starts the next block.**

- [x] 🤖 Goal and highlight math in `packages/training` and the Swift port,
      fixtures `block-goals` and `check-in`.
- [x] 🤖 Block goals stored and synced as `LifterGoal` kind `lift_set`; the
      AI reads them in `get_home_context`; Home's Goal widget leaves them out.
- [x] 🤖 Goals screen at a block's start and the goal sheet (typed weight and
      reps, the pace it needs).
- [x] 🤖 Check-in screen, the Monday card on Today, Goals and Check-ins on the
      program page; Reports and the old block card go, and Sunday's summary
      notification opens the check-in.
- [x] 🤖 Change sets per muscle from a check-in through Review changes, and
      the last week's check-in with the next block's changes.
- [x] 🤖 Ask your AI about the week from a check-in; its saved report shows
      under the verdict.

### Body weight and measurements

Strong, Hevy and MacroFactor track body weight, measurements and progress
photos. Topset reads body weight from Apple Health only. **Done when Connor
logs his weight and waist in Topset, sees their trend, and they appear in
Apple Health.**

- [x] 🤖 Design the screens on the canvas (where they live, the chart,
      entry). Connor picked Body on You, under the profile (14 Dec).
- [x] 🤖 Log body weight and measurements (waist, chest, arms, thighs and
      others), written to Apple Health and read from it, in pounds and
      inches. Weight, waist and body fat go to Health; the others have no
      Health type and stay in Topset.
- [x] 🤖 Progress photos kept on the phone only, never synced or read by an
      AI.
- [x] 🤖 An MCP read of body weight and measurements over time (`get_body`).

### Simulated lifters

Simulated lifters train a year against the progression math
(`packages/training/test/simulation.test.ts`; verify runs 20, CI 20 on a
seed from each commit), and two of them log that year through the server
(`apps/api/test/simulatedYear.test.ts`).
**Done when a 100-lifter report has no finding a coach would call wrong.**

- [x] 🤖 Simulator, checks, nightly workflow; fixed what the first runs found:
      assisted lifts losing help after a failed set or a layoff, RPE 6 at the
      top of the range (4+ left) too small to move a set, a third stall
      holding a load the lifter misses, AI lifts not ramping while they find
      their weight.
- [x] 🤖 The app runs a program's planned deload weeks: lighter loads and
      fewer sets that week, with a "Deload week" reason, and those sessions
      (and whole days made lighter for the week) marked so progression skips
      them.
- [x] 🤖 Lifts trained above 12 reps and lifters who only rate RPE 6 find
      their weight: calibration reads sets up to 20 reps and RPE 6 as noisier
      readings ([RFC 0025](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0025-training-rules-from-simulated-lifters.md)).
- [x] 🤖 A drop that rounds to a big kit step (10 to 5 lb dumbbells) holds,
      so dumbbell lifts build reps instead of cycling between two weights.
- [x] 🤖 Stalls count against the 6 sessions before each run and restart
      after a break of more than 2 weeks, so an old best or an injury no
      longer reads "No e1RM gain in 30 sessions".
- [x] 🤖 A weak lifter's deadlift asks for the load that fits, down to the
      empty bar, and the lift's Why this weight says to set the bar on blocks or stacked
      plates under plate height (Connor picked, 15 Dec).
- [x] 🤖 The server marks an early deload's sessions as deloads too, and
      any day made lighter as a whole, as the phone does, so `get_program`'s
      next targets skip them.
- [x] 🤖 The phone judged stalls from a lift's last 6 sessions, too few for
      the second stall's drop; it now reads 15 when a workout finishes.
- [x] 🤖 Two simulated lifters (pounds and kilograms, each with a break)
      sync their year to the server, and an AI reads it back every four
      weeks and saves a check-in: every read in its contract and unit, no
      broken numbers, reads inside 300 ms, and the server's calibration
      agrees with the phone's. A sim run had left display strings in pounds
      for a kilogram lifter; it now puts the unit back.

### Pounds or kilograms

Lifters pick their unit in You › Units and equipment; every load reads, types
and rounds in it ([RFC 0022](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0022-weight-units.md)). **Done when switching
to Kilograms shows a 20 kg bar, kilogram plate math and kilogram loads on
every screen, widget and export, and Claude quotes your loads in kilograms.**

- [x] 🤖 `units` setting, synced, with the region's unit for a new lifter.
- [x] 🤖 Native Units menu; footers under Units and Gyms removed.
- [x] 🤖 One load formatter and typed-load reader on the phone; every screen,
      widget, Live Activity and the CSV export use it.
- [x] 🤖 Plate math, rounding, milestones and starting weights on the
      lifter's unit's grid; switching moves gyms and steps to that unit.
- [x] 🤖 Lint: Swift strings name no weight unit outside the formatter.
- [x] 🤖 Lint: TypeScript display strings name no weight unit outside the
      formatter, after a load or in a sentence.
- [x] 🤖 Perf test: 10,000 loads format in under 10 ms.
- [x] 🤖 Server display strings, report figures and insight checks in the
      lifter's unit; `get_athlete` returns `units`; AI-written loads round to
      the lifter's default gym; instructions and glossary updated.

### Notes that stick to an exercise

Machine settings and cues you want every time ("Seat 4, pin 6"). Hevy has
it on its roadmap. **Done when a note set on a lift shows the next time that
lift comes up, in any program.**

- [x] 🤖 A pinned note per exercise, set from the lift's ⋯ menu, shown
      under its name in the workout and on its Exercise screen, separate
      from a single workout's note.
- [x] 🤖 Synced, and read by `get_athlete` or `search_exercises` so an AI
      sees the setup notes.
- [x] 🤖 On the canvas Workout page.
- [x] 🙋 Pick an option on the canvas (NT.C: one Note sheet with a Show
      every time switch).
- [x] 🤖 The superset card shows each lift's pinned note under its name.

### More AI clients

- [x] 🤖 Gemini and Grok Build (formerly Cursor) setup steps. They ship in
      the app beside Claude's and ChatGPT's (`AIClient`), not from the API.

### Coaching evals, round 2

The 50 asks live in `apps/api/test/coachingAsks.json` and replay in
`coachingAsks.test.ts`; scores per run are in `coachingScores.json` (4.3 → 4.5
on 15 Dec, 4.58 on 16 Dec). These are the asks still under 4.

- [x] 🤖 Ask 24 (3/5): a missed week hides RPE drift. The overhead press went
      52.5 × 8 @ 7 → @ 9 over five sessions, but the flag window holds one,
      so `rpe_drift` is false and the summary never names it. Count the last
      three sessions of a lift, not three calendar weeks.
- [x] 🤖 Ask 45 (3/5): "Is my RPE accurate?" has no read. Add what each
      rated set's reps say its RPE was, next to what was logged.
- [x] 🤖 Ask 50 (3/5): "Two weeks away, what happens?" Nothing says what a
      break does to the program (weeks keep counting, targets hold). Say it
      in get_program or the methodology resource.

### Quiet and native design

[RFC 0026](rfc/0026-quiet-and-native-design.md), accepted 16 Dec from the
Apple design critique.

- [x] 🤖 Quiet type: bold titles, semibold sentence-case labels, heavy only
      in the `xl` and `hero` number styles; SwiftLint `quiet_type` and
      `sentence_case`.
- [x] 🤖 SF Symbols for every interface icon; the custom symbol set is gone;
      SwiftLint `sf_symbols`, and `check:repo` refuses a `.symbolset`.
- [x] 🤖 One surface per group: `StatFigure` replaces `StatTile`, no tinted
      tile on `EmptyCard`; `cards_from_design_system` covers every surface.
- [x] 🤖 One palette (part 4): system grouped backgrounds, one raised
      surface in both themes, one set of status colours, lines without
      gradients, one blue tint.
- [x] 🤖 Appearance follows the phone's light or dark setting by default
      (part 4); dark stays one tap away in Appearance.
- [x] 🤖 Native sizes and shapes (part 5): glass only on floating controls,
      nothing under 11 pt, 50 pt buttons off the live
      workout, concentric corners and fewer radius tokens.
- [x] 🤖 ⓘ buttons on three topics only (part 6): RPE, calibration and
      volume; the other labels say enough alone.

### Welcome back on sign-in

You › Account › Sign out keeps everything in the account and clears the
phone. Signing in again, or on a new iPhone, brings it all back.

- [x] 🤖 After sign-in, read the profile, settings and gyms; a lifter with a
      profile on the server skips setup.
- [x] 🤖 Pull past workouts (`GET /v1/sessions`, paged back by its `earlier`
      date) into the phone's store, with a Restoring line on Home while it runs.

### Profile photo

The lifter's own photo, picked in You › Account, shows in every avatar of
theirs: `ReviewAvatar` (Change log, version history and Review changes rows),
the You tab's profile row and its Account row. One small square JPEG in the
app's own folder (`Store/ProfilePhoto`), never synced or exported.

- [x] 🤖 Pick a photo in Account with `PhotosPicker`, shown in a circle and
      kept on the phone, with Remove photo beside it; the symbol stays until
      one is set.
- [x] 🤖 Show the photo wherever the lifter's avatar appears: `ReviewAvatar`
      `.you` and `.aiEditedByYou`, and the You tab's Account row.
- [x] 🤖 Draw the photo on the canvas You and Programs boards.

### Apple critique fixes

Picked by Connor on 15 Dec (all 15); he approved the canvas the same day.
A new critique comes every Monday.

- [x] Current set is the biggest thing in the live workout table (Workout page).
- [x] Blue only on things you can tap: records gold with a star, gains green
      with an arrow, top sets bold ink, eyebrows and badges grey.
- [x] Add a lint rule that keeps the tint off plain Text (`tint_means_tap`).
- [x] Tab bar shrinks on scroll (`tabBarMinimizeBehavior(.onScrollDown)`),
      with the workout accessory going inline.
- [x] Every bottom dock sits in `safeAreaBar`, with the scroll edge fade
      (`dock_in_safe_area_bar`).
- [x] The ⋯ menu on a lift has six rows, with History · Note · Swap on top.
- [x] One chart in Health's pattern: segmented range on top, header shows the
      point you touch, gain in green.
- [x] The tab is called Today.
- [x] Home card corners say when, with a chevron on cards that open.
- [x] Add exercise in the live workout: muscle chips, the same `FilterChips`
      and `MuscleFilter` as the program editor's chooser (search at the
      bottom with dictation is built).
- [x] Sheets close with ✕ and save with ✓ (`Button(role: .close/.confirm)`).
- [x] Swipe to delete in lists, alongside the long-press sheet: Body entries
      and finished programs, with Undo.
- [x] Zoom transitions from a card to its screen: Today's card into the
      live workout, a lift's and Bodyweight's widgets into their sheets.
- [x] Body sits in the profile group on You, its icon the same colour as the
      other rows.
- [x] One level of cards on the workout summary.
- [x] Setup has no step bar; Not now sits under Continue.

### Coaching evals

Fifty real coaching asks played against the MCP server on the `week3` and
`stalled` seeds (`pnpm db:reset --seed stalled`); `apps/api/test/coachingEvals.test.ts`
holds what each fixed answer needs.

- [x] 🤖 Run the 50 asks and fix what the tools got wrong (kg loads, hidden
      stalls, carried loads, tonnage, per-muscle chest, field descriptions).
- [x] 🤖 A lighter off day's diff names each lift's new load ("Back Squat
      115 kg"), not "Planned loads −10%", so the AI can tell the lifter what
      to put on the bar.
- [x] 🤖 History logged in pounds reads "97.52 × 6" after a switch to
      kilograms (215 lb); round loads that were entered in pounds so they
      read like plates.
- [x] 🤖 Re-run the asks after each change to a tool's output or the server
      instructions (a rule in `apps/api/AGENTS.md` now).
- [x] 🤖 Make the evals repeatable: keep the 50 asks in the repo, each with
      the tool calls it needs and a checklist of what an excellent answer
      says, and have a thread replay them after every MCP change and post the
      scores before and after. Today the 1–5 scores are a one-off judgment in
      the 15 Dec scorecard.

### Info sheets for the rest of the app

[RFC 0019](rfc/0019-progressive-disclosure.md): explanations move out of grey
footers into one ⓘ sheet per topic (`InfoTopic`, `InfoHeader`), and the RFC
now says when a sheet is the right tool, where its button goes and how it
reads. Done 15 Dec: every topic opens from the same kind of header everywhere.

- [x] 🤖 `InfoTopic`, `InfoSheet`, `InfoButton`, `InfoHeader`; Sets per muscle
      on Build › Your week and Review changes (Connor picked A, 15 Dec): status
      words and glyphs against each muscle's own band, the hatched gap, and its
      sheet.
- [x] 🤖 RPE: Progression setup, Settings › Training and the sets-and-reps
      editor open one sheet; their three footers are gone.
- [x] 🤖 How weights go up (double progression): Settings › Training, Build ›
      the basics and Edit program; the sets-and-reps editor keeps its one-line
      range note.
- [x] 🤖 Deload: Build › the basics and Edit program.
- [x] 🤖 Estimated one-rep max: History's lifts list and the import preview.
- [x] 🤖 Plates and rounding: Your gym in setup and Settings › a gym.
- [x] 🤖 What your AI can do: the AI connection screen.
- [x] 🤖 Versions and undo: the Change log and a day's "From now on".
- [x] 🤖 Home's "How check-ins work" is an `InfoSheet` on the switches'
      header; the plan each AI app needs stays on screen under its steps.
- [x] 🤖 `check:repo` fails on a footer past two sentences or 25 words
      (`scripts/src/sectionFooters.ts`).
- [x] 🤖 RFC 0019 extended with when to use a sheet, the five patterns, and
      the coach voice; explainer board "0.12 Info sheets" on the canvas Design
      system page.

### Every exercise type

Planks, carries, cardio and assisted lifts log, plan, progress and chart like
any lift, on the same set table ([RFC 0024](https://github.com/Littletonconnor/topset/blob/5a1d0a121b755a3e208379ebe262e48cc9374e5d/rfc/0024-exercise-types.md);
canvas pick A, 14 Dec). **Done when a plank, a farmer's carry and a rower
piece can be planned, logged and charted.**

- [x] 🤖 Design set entry for time, distance with load, assisted and
      cardio on the canvas (ET.0–ET.C1; Connor picked A).
- [x] 🤖 Server: seconds held in `reps` read as seconds; a synced set
      missing its type's field is stored and reported.
- [x] 🤖 Phone: `durationS` and `distanceM` on its sets, sent as
      `duration_s` and `distance_m`.
- [x] 🤖 Catalog `distance_unit` (short, long, metres) and one distance
      formatter in the lifter's system.
- [x] 🤖 Target kinds `time` (range, load), `distance` and `assisted`;
      next targets with seconds and distance; `validate_program` checks the
      kind against the exercise.
- [x] 🤖 Progression for holds, weighted holds, carries, assisted and
      cardio, with shared fixtures in `packages/training`.
- [x] 🤖 The set table's columns by type, with the hold timer in the row
      and pace under Last time.
- [x] 🤖 Add exercise lists all 677, with the type under the name.
- [x] 🤖 The program chooser and Swap list all 677 too.
- [x] 🤖 Each type in the program editor: a hold's seconds, a carry's or
      cardio's distance, an assisted lift's help; Last time in its columns.
- [x] 🤖 History charts each type by its best (longest hold, heaviest
      carry, farthest, best pace); sets read in their columns;
      `get_exercise_progress` returns `measure`; cardio goes to Apple Health
      as its own workout of the matching type with its distance (Health keeps
      one activity type per workout).
- [x] 🤖 Canvas: replace the options with the built boards.
- [x] 🤖 New exercise asks how it's logged (weight and reps, reps,
      assisted, hold, weighted hold, carry or cardio), guessed from the
      closest catalog exercise, so a lifter's own plank, sled or bike logs
      in its columns.
- [x] 🤖 An assisted lift done with no help at the top of the range points
      to the bodyweight lift instead of holding at 0.

### Supersets in the workout

Programs can store a superset, but the live workout doesn't group them.
**Done when a superset in a program runs as one round: lift A, lift B, then
rest.**

- [x] 🤖 Design three options on the canvas Workout page, under "Options to
      pick: supersets" (13 Dec): A one card with one table, B two linked
      cards, C a round at a time, plus how you make one.
- [x] 🙋 Pick A, B or C on the canvas: A, one card with one table (Connor,
      13 Dec). The canvas section "Supersets" (S.1 to S.9) is the design.
- [x] 🤖 The workout shows a superset as one card: A and B lines, then one
      table whose rows alternate 1A, 1B, 2A. After A the rest bar says Go
      and names B; the superset's rest starts after the round.
- [x] 🤖 Every column lines up exactly (Connor, 13 Dec): the A/B lines, the
      header and every row share one grid, Last time is the only flexible
      column and clips, and numbers never shift between rows.
- [x] 🤖 Make one from a lift's ⋯ › Superset with…, picking the lifts, the
      rest after each round, and Today only or From now on.
- [x] 🤖 Edit everything a lifter expects: the Superset row's ⋯ (Edit
      superset, Add round, Remove last round, Move up, Move down, Ungroup,
      Remove both lifts) and each lift's ⋯ (Do it first or second, Take
      out of superset, Swap, History, Note, Remove). Edit superset reorders
      the lifts, adds a third for a giant set, sets the rest, and ungroups.
- [x] 🤖 Drag to move: touch and hold the Superset row to move the pair as
      one block, or drag a lift out of it. Logged sets move with their
      lift; Ungroup keeps them, with Undo.
- [x] 🤖 Swipe left on a row deletes that one set, as on any lift.
- [x] 🤖 The program day editor uses the same sheet and grouping: an
      exercise's ⋯ › Superset with… or Edit superset picks the lifts, their
      order and the rest after each round, which the last lift keeps.
- [x] 🤖 The phone syncs each lift's superset letter, so `get_sessions`
      keeps the grouping.
- [x] 🤖 History and export show the grouping: a day's lift reads
      "Superset with …", the CSV has a `superset` letter column that Import
      reads back (and Hevy's `superset_id`), and the JSON keeps each lift's
      letter.

### Do this again

Every big app has a quick way to repeat a workout. Topset does it from a
past session rather than with templates (Connor, 13 Dec). **Done when
Connor starts today's workout from last Saturday's in two taps.**

- [x] 🤖 "Do this again" on a past workout (History day sheet and ⋯): it
      starts a workout with the same lifts and sets, with each lift's
      targets from its latest numbers, not a copy of old loads.
- [x] 🤖 On the canvas History and Workout pages.
- [x] 🙋 Pick an option on the canvas (DA.A: one button at the foot of the
      day sheet, also in its ⋯ menu).

### Records per lift

Strong and Hevy show every rep-max. **Done when an Exercise screen lists
the best load at 1 to 10 reps, each with its date.**

- [x] 🤖 A rep-max table on the Exercise screen: best load for 1 to 10
      reps, the date, and the estimated load for those reps now, from
      `packages/training` with Swift fixtures.
- [x] 🤖 `get_exercise_progress` returns the same table.
- [x] 🤖 On the canvas History page.
- [x] 🙋 Pick an option on the canvas (RM.B: a records table).

### Workout complete screen

The screen after Finish should read as a clear end to the session and tell
the lifter what changes next time, with no dead space. **Done when every lift
in the workout shows its next target and why, new bests read plainly, and the
layout is redrawn on the canvas first and then built to match.**

- [x] 🤖 Canvas first: redraw the Workout complete boards on the Workout
      page as options to pick (summary, new bests, next time, note, Done).
- [x] 🤖 Next time lists every lift, not just the ones that moved, each with
      its target and the reason line from the new progression rules
      (add weight, add reps, hold, lighter), instead of "3 other exercises
      unchanged".
- [x] 🤖 New bests explain themselves in plain words (an e1RM best from
      105 × 7 @ 8 reads as a best, not a bare "Est. 1RM 137 lb").
- [x] 🤖 Use the empty space well: the session's lifts and sets at a glance,
      and lifts still finding their weight say so.
- [x] 🤖 Build the picked design and update its canvas boards to match.
- [x] 🙋 Pick an option on the canvas.

### Verified pushes

A push carries only content `pnpm verify` passed on, from every clone
([RFC 0001](rfc/0001-agent-first-repo.md)).

- [x] 🤖 A passing `pnpm verify` records the tree it checked; edits during the
      run, other than the ratchets file, record nothing.
- [x] 🤖 Pre-push hook in `scripts/hooks/`, turned on by `pnpm install`.
- [x] 🤖 `pnpm verify` runs every step and package after a failure and lists
      each one.
- [x] 🤖 AGENTS.md: verify before every push, never `--no-verify`.

### Feedback from lifters

Once other people use the app, they send feedback from it in a few taps, and
Connor's own AI reads it alongside everything else. Works offline like every
other write.

- [x] 🤖 "Send feedback" in Settings: a text box plus the app version,
      device and current screen, written locally and sent through the outbox.
- [x] 🤖 A `feedback` table in Supabase, one row per message, readable only
      by the developer, never by other lifters.
- [x] 🤖 A developer-only MCP tool that lists new feedback (`list_feedback`,
      with `since`), so Connor's AI can pull it in, sort it and turn it into
      TODO items.

### Programs follow-ups

- [x] 🤖 MCP tools and the `topset://exercises` resource name the lifter's
      custom exercises; today an AI sees their ids. `search_exercises` and the
      resource list them first; `get_program` and `get_sessions` name them.
- [x] 🤖 "Swap this week only" on the day editor's long-press sheet, beside
      "Change this week only"; it writes a `swap_exercise` override.
- [x] 🤖 A phone restoring from the server names the AI behind each version
      it pulls (they show as "AI").

### TestFlight from pull requests

- [x] 🙋 Join the Apple Developer Program ($99 a year).
- [x] 🙋 Register the `app.topset.Topset` bundle ID, create the Topset app
      record in App Store Connect, and add yourself to an internal TestFlight
      group.
- [x] 🙋 Create an Admin team API key and add the `APPLE_TEAM_ID`,
      `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_PRIVATE_KEY` repo secrets.
- [x] 🤖 Pull requests with the `testflight` label upload to TestFlight and
      comment the build number (`.github/workflows/testflight.yml`). First
      upload 11 Dec; automatic uploads after CI ended 12 Dec.

### Health and widget capabilities

- [x] 🙋 In developer.apple.com › Identifiers, turn on HealthKit and App
      Groups for `app.topset.Topset`, register the App Group
      `group.app.topset.Topset`, and register `app.topset.Topset.Widgets`
      with the same App Group (RFC 0014). Signed builds need all three.

### Milestone 2 check

- [x] 🙋 In Claude, ask for a 12-week program. Accept it, then ask Claude to
      read it back. Done 11 Dec with an 8-week program: Claude built "8-week
      strength starter", Connor accepted it, and `get_program` reads it back.

### Tool sweep

`apps/api/test/sweep.test.ts` runs every route and tool; each new tool adds a
case (`pnpm new:tool` does it).

- [x] 🤖 Every tool and route called over real HTTP against seeded Postgres.
- [x] 🤖 Output parsed with its schema.
- [x] 🤖 Refused without its scope: each tool is hidden from, and answers
      `scope_missing` to, a connection with every scope but its own.
- [x] 🤖 Latency budgets from `perf-budgets.json`: reads p95 ≤ 300 ms,
      writes p95 ≤ 500 ms.
- [x] 🤖 A session sent with exercise or set ids that another session already
      uses answers 409, not 500.

### MCP write tools

- [x] 🤖 `validate_program`, `propose_program`, `propose_program_change`,
      `propose_session_adjustment`.
- [x] 🤖 `log_session`, `add_note`, `withdraw_proposal`, `revert_change`.
- [x] 🤖 `list_changes`, the change log the writes fill (moved here from the
      reads: it has nothing to list until writes land).
- [x] 🤖 `get_program` lists pending and recent proposals (empty until then).
- [x] 🤖 Every write needs a reason and an idempotency key, lands in the change
      log, and can be undone.
- [x] 🤖 Limits per connection: 10 writes a minute, 20 proposals a day.
- [x] 🤖 Limit per connection: 60 reads a minute.
- [x] 🤖 Connections come from the OAuth sign-in (with the auth spike); under
      dev sign-in MCP still runs as a "Dev" connection with every scope.

### Sign in and first run

- [x] 🤖 Sign in with Apple.
- [x] 🤖 Email sign-in as the fallback.
- [x] 🤖 The app signs in with Supabase Auth (Apple and email code), keeps the
      session in the Keychain, and syncs as that account. The consent page
      asks a lifter with no profile on the server to do this first.
- [x] 🤖 Onboarding's two required answers: goal and experience.
- [x] 🤖 Skip straight to Home after them.
- [x] 🙋 Turn on Sign in with Apple for the App ID `app.topset.Topset`
      (developer.apple.com › Identifiers), then tell a thread to add the
      entitlement.

### Linux CI: Swift beside TypeScript

- [x] 🤖 The Swift steps (swift-format, SwiftLint, the generated Swift API
      files and the Linux-safe targets' tests) run as their own job beside
      the TypeScript packages, so pulling the `swift` image (about 26 seconds)
      and the Swift build (about 55) are off the critical path. Saving the
      image to the Actions cache would not beat that pull, so the job caches
      `scripts/linux.sh`'s build folder instead. The TypeScript packages
      still run one at a time, for the speed budget tests.

### iOS check: first pass

- [x] 🤖 Boot the simulator once, in the background, and run the tests on
      it rather than on cloned simulators. Screenshots went from 3m40s to
      46s.
- [x] 🤖 Compile for a generic simulator (`build-for-testing`, then
      `test-without-building`), so compiling never waits on the booting
      simulator.
- [x] 🤖 Name the TopsetKit test scheme instead of asking
      `xcodebuild -list`, which resolved packages for half a minute.
- [x] 🤖 Build the app with the same settings as the tests.
- [x] 🤖 Xcode's compilation cache on, kept between runs with
      `actions/cache`; index store off for command-line builds.
- [x] 🤖 A change to Markdown files alone skips the iOS workflow.
- [x] 🤖 Record the timings. Before: 15m14s (run 48907985963). After the
      first pass, 12 Dec: 10m27s on main (run 48912855842: tests compiled
      in 4m35s, ran in 1m30s, app build 1m27s, screenshots 47s) and 11m15s
      on a pull request (run 48912557977, where the screenshots still waited
      3 minutes for the simulator).

### Domain on Cloudflare

`topset.app` was taken, so the domain is `gettopset.app` and the MCP address
is `mcp.gettopset.app/v1`.

- [x] 🙋 Create a Cloudflare account.
- [x] 🙋 Buy `gettopset.app` in Cloudflare › Domain Registration.
- [x] 🙋 In Railway, add the custom domain `mcp.gettopset.app` (port 8080) to
      the API service.
- [x] 🙋 In Cloudflare › DNS, add the CNAME `mcp` pointing at the Railway
      target (proxied), and the TXT record `_railway-verify.mcp`.
- [x] 🙋 In Cloudflare › SSL/TLS › Overview, set the mode to **Full** (not
      Full (strict)).
- [x] 🤖 Check `https://mcp.gettopset.app/healthz` answers once Railway shows
      the domain as verified. If MCP streaming or sign-in misbehaves through
      the proxy, set the record to DNS only.

### Railway

The API runs on Railway; the database stays on Supabase. See
[RFC 0010](rfc/0010-third-party-services.md).

- [x] 🙋 Create a Railway account and connect it to GitHub.
- [x] 🙋 Create a project from the `topset` repo.
- [x] 🤖 `.railway/railway.ts`: build and start commands, Node 24, the
      `/healthz` route, the region; add `.railway/` to the placement check.
- [x] 🤖 `/healthz` checks the database; migrations run as the pre-deploy
      command.
- [x] 🤖 Environment variables from `.env.example`, set in Railway.
- [x] 🤖 Deploy on every merge to `main`, with Wait for CI on.
- [x] 🤖 Check the Railway-provided address answers the health check.

### Export

- [x] 🤖 Export everything as JSON.
- [x] 🤖 Export sets as CSV.
- [x] 🤖 Export in Settings › Your data.
- [x] 🤖 Export screen: spreadsheet first, a range menu (this month to all
      time) and custom months on the native month-and-year wheel.

### Import

- [x] 🤖 Import from Strong, Hevy and CSV.
- [x] 🤖 Undo an import.
- [x] 🤖 The Import step in setup, after Connect your AI, and Settings ›
      Import history.

### Reports in the app

- [x] 🤖 Week reports from synced stats.
- [x] 🤖 Check-in and block review cards on Home.
- [x] 🤖 Program › Reports.
- [x] 🤖 Weekly summary notification, off by default; Sunday's notification
      uses the AI headline.

### Profile and AI connections on the server

Setup and Settings save on the phone only so far, like programs did.

- [x] 🤖 Athlete, settings and gyms through the API, so your week, limits,
      gym and progression rule reach your AI.
- [x] 🤖 `GET /v1/connections`, checked every few seconds while Connect your
      AI is open, so it moves on by itself; per-connection auto-accept and
      health sharing go to the server. A push instead of the check needs APNs
      (see TestFlight).
- [x] 🤖 Disconnect revokes on the server: `DELETE /v1/connections/{id}` sets
      `revoked_at`, sent through the outbox after the local write. Ship it with
      `GET /v1/connections`, because the phone only gets connection rows from
      the server, so Disconnect can't be reached before then.
- [x] 🤖 A Home card offering "Connect your AI" when setup skipped it.
- [x] 🤖 AI draft, workout still running, new best and weekly summary
      notifications, each with its switch in Settings › Notifications.

### Offline sync

- [x] 🤖 Every tap writes locally first.
- [x] 🤖 Outbox that pushes to the API when there is signal (waits for an
      account; sign-in to the API comes with Supabase Auth).
- [x] 🤖 Lint rule: no spinners in features.

### Logging

- [x] 🤖 Live workout screen: one-tap set, steppers, RPE strip.
- [x] 🤖 Rest timer starts on log, with haptics.
- [x] 🤖 Resume after the app is killed.
- [x] 🤖 Log-a-set budget (≤ 50 ms) as a performance test.

### Swift codegen

- [x] 🤖 `pnpm gen` writes the Swift API client (swift-openapi-generator).
- [x] 🤖 `packages/tokens` and the generated `Tokens.swift`.
- [x] 🤖 `pnpm gen` writes the SwiftData models from the Zod schemas.
- [x] 🤖 Move `TopsetAPI` and the outbox onto the generated route table
      (`APIClient/Generated/Routes.swift`), with every route the phone calls
      in `packages/schema/src/routes.ts`. Bodies stay hand-written records:
      the generated types drop a null field, and the contract tells null from
      missing.

### Apple Health

- [x] 🤖 Read HRV, resting heart rate, sleep and bodyweight, and send them to
      the API (`POST /v1/metrics`, RFC 0014).
- [x] 🤖 Write strength sessions back to Health.
- [x] 🤖 Readiness on Home.

### Live Activity

- [x] 🤖 Rest timer on the Lock Screen and in the Dynamic Island, with one
      Log set button.

### Widgets

- [x] 🤖 Home Screen widgets: Today, This week, One lift.
- [x] 🤖 Lock Screen and StandBy widgets.

### Programs on the server

- [x] 🤖 `GET`/`PUT /v1/programs` so programs built or edited on the phone
      reach the API (and the AI), and the phone pulls versions the AI made.
- [x] 🤖 Change log ids shared with the server, so Undo on the phone reverts
      the server's change too.
- [x] 🤖 "This week only" for deletes and session adjustments (per-week
      overrides).
- [x] 🤖 Custom exercises in the exercise chooser.

### Rest of onboarding

- [x] 🤖 Schedule, gym and progression steps.
- [x] 🤖 Health and notification primers.
- [x] 🤖 Connect your AI (steps, sign-in, done); ChatGPT, Cursor and Gemini
      reuse Claude's three screens.
- [x] 🤖 After connecting, offer "Accept small tweaks automatically" once, off
      by default.
- [x] 🤖 First program.

### Settings

- [x] 🤖 The settings screens from the canvas.

### Swift formatting and lint

- [x] 🤖 RFC choosing swift-format or SwiftFormat (RFC 0004: swift-format).
- [x] 🤖 The formatter inside `pnpm verify` and `pnpm check`.
- [x] 🤖 SwiftLint with opt-in rules named one by one, all errors, counted
      in `scripts/ratchets.json` like Oxlint's overrides.
- [x] 🤖 Rule in `AGENTS.md`: any new language gets its formatter in `verify`.
- [x] 🤖 A check that every Swift target carries RFC 0003's settings.
- [x] 🤖 `.xcode-version` and `.swift-version`, and a check that they name the
      same Swift release.

### Swift training math

- [x] 🤖 Port e1RM, tonnage and progression to the Training target, tested
      against the TypeScript JSON fixtures.
- [x] 🤖 Port muscle-group volume and readiness.
- [x] 🤖 `pnpm swift:test`: the Linux-safe targets (Training, Contracts,
      APIClient) tested on Linux inside `verify`. `check:repo` already fails
      on any fixture `Tests/TrainingTests` skips.
- [x] 🤖 Contract tests: the generated Swift types decode every schema
      fixture, including `fixtures/released/`.

### CI on macOS

- [x] 🤖 A macOS job that runs when iOS, schema, tokens or training change.
- [x] 🤖 Build, Swift tests, and screenshots attached to the pull request.

### MCP prompts and resources

- [x] 🤖 The five prompts (Build me a program, Weekly check-in, Debrief, Review
      my block, Why am I stuck), listed by scope, with lift completion.
- [x] 🤖 The four resources (glossary, program schema, exercises, athlete).
- [x] 🤖 Server instructions with the voice rules.

### Programs and proposals

- [x] 🤖 Program screen and editing by hand.
- [x] 🤖 Reviewing an AI proposal: Accept, Edit, Reject.
- [x] 🤖 Change log with Undo.

### Home, History, Exercise

- [x] 🤖 Home with today's session and Start.
- [x] 🤖 History calendar and past workouts.
- [x] 🤖 Exercise screen with the e1RM chart.

### MCP read tools

- [x] 🤖 `get_athlete`, `get_training_summary`, `get_sessions`,
      `get_exercise_progress`.
- [x] 🤖 `get_readiness`, `get_program`, `search_exercises`.
- [x] 🤖 Titles, read-only annotations, strict inputs, fixable tool errors,
      opaque cursors, and tools/list filtered by the connection's scopes.

### Architecture lint

The rest of the strict and stylistic rules, import boundaries per library,
and Topset's own lint rules (RFC 0004, 11 Dec).

- [x] 🤖 225 → 396 named rules, all errors, with the code fixed to pass.
- [x] 🤖 Each library used from one API folder; `packages/training/src`
      imports only its own files; shipped code imports no tests.
- [x] 🤖 Plugin in `scripts/src/lint/`: pounds-only, no-ambient-time,
      service-caller, contract-in-schema, no-catch-all-names, each tested.
- [x] 🤖 camelCase file names, enforced; generators write camelCase.

### RFC enforcement

One check, ratchet or generator for each promise in RFCs 0002 to 0009 that
runs on Linux (11 Dec).

- [x] 🤖 0002: `pnpm new:tool`, `new:entity`, `new:migration`, `new:rfc`.
- [x] 🤖 0003: one `tsconfig.base.json` with `noImplicitReturns` and
      `erasableSyntaxOnly`; `oxlint.config.ts` type-checked; lint overrides
      can only go down.
- [x] 🤖 0004: `process.env` only in `config/`, no bare `fetch`, no kg in the
      generated contracts.
- [x] 🤖 0005: tests shuffled with no retries, test counts can only go up,
      every training fixture run, released fixtures parsed.
- [x] 🤖 0006: the route and tool sweep; the pull request template, and a
      check that each description says what changed.
- [x] 🤖 0008: `perf-budgets.json`, each budget tied to its test, raised only
      with a new reason.
- [x] 🤖 0009: exact versions in every `package.json`; generated files marked.

### API skeleton

See [RFC 0010](rfc/0010-third-party-services.md).

- [x] 🤖 `apps/api` with Hono, Drizzle and the first migration.
- [x] 🤖 Layers: `http/` and `mcp/` call `services/`; only services touch `db/`.
- [x] 🤖 `pnpm dev` serves the API and MCP server, logs JSON to `.logs/api.log`.
- [x] 🤖 `apps/api/AGENTS.md`.

### Per-user data

- [x] 🤖 Every table keyed by user.
- [x] 🤖 Every service call scoped to the signed-in user.
- [x] 🤖 A test that one user can never read or write another user's data.

### API stack

- [x] 🤖 [0010](rfc/0010-third-party-services.md): Hono 4, the MCP SDK, Drizzle with
      postgres.js, Postgres 17 in Docker (accepted 11 Dec).

### Repo on GitHub

- [x] `main` is on GitHub at `Littletonconnor/topset`, and the repo stays
      public (11 Dec).

### RFCs 0001 to 0009

- [x] 🤖 `rfc/AGENTS.md` with the RFC process and template.
- [x] 🤖 Write RFCs 0001 to 0007 for Swift and TypeScript.
- [x] 🤖 0008 Instant (budgets and rules) and 0009 Monorepo and codegen.
- [x] 🙋 Agree RFCs 0001 to 0009 (all accepted, 11 Dec).

### RFCs for decisions already made

- [x] 🤖 [0010](rfc/0010-third-party-services.md): Supabase for Postgres, and Supabase
      Auth as the OAuth 2.1 server with WorkOS AuthKit as fallback.
- [x] 🤖 [0010](rfc/0010-third-party-services.md): Railway for hosting the API.

### Repo checks

- [x] 🤖 `pnpm check <file>`: lint, types and related tests for one file.
- [x] 🤖 `pnpm check:agents` inside `verify`: guides under 150 lines, no dead
      paths or commands, no shouting, `CLAUDE.md` only imports `AGENTS.md`.
- [x] 🤖 Root `AGENTS.md` rewritten: commands, layout, rules, done and the
      Instant budgets. No agent hooks (11 Dec).

### Lint and strict types

- [x] 🤖 Oxlint with every rule named at error, type-aware, inside `verify`
      (`oxlint.config.ts`).
- [x] 🤖 `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes` in every
      package.
- [x] 🤖 Disable comments fail `verify`.

### Structure check

- [x] 🤖 Script in `scripts/` that fails when a file is outside its one home.
- [x] 🤖 Fails when an import points up a layer (Swift targets and packages in
      `scripts/`, API folders in Oxlint).

### Design

- [x] Screens, onboarding, settings, MCP contracts, voice and progress reports
      on the canvas.

### Decisions

- [x] Onboarding requires only goal and experience; everything else is
      skippable (3 Dec).
- [x] The API is hosted on Railway (3 Dec).
- [x] The MCP address is `mcp.gettopset.app/v1` (3 Dec; `topset.app` was
      taken, so the domain is `gettopset.app`, 12 Dec).
- [x] Dumbbell tonnage counts one hand, as logged (3 Dec).
- [x] ChatGPT, Cursor and Gemini reuse Claude's three connect screens (3 Dec).
- [x] "Accept small tweaks automatically" is offered once after connecting,
      off by default (3 Dec).
- [x] Email is the fallback sign-in (3 Dec).
- [x] Tagline: "Log the set. Your AI does the rest." (3 Dec).
- [x] Reports send no notification of their own; they wait on Home (3 Dec).
- [x] With Weekly summary on, Sunday's notification uses the AI headline
      (3 Dec).
- [x] Topset never starts a check-in; you run the prompt in Claude or
      schedule it there (3 Dec).
- [x] Every finished week shows its numbers and charts in Reports, even with
      no AI (3 Dec).
- [x] Secondary muscles count as half a set (3 Dec).
- [x] "Let my AI adjust" falls back to double progression after 10 days with
      no AI change (3 Dec).
- [x] Technical defaults: slugs as ids, stable day and slot keys, and undo
      makes a new version (3 Dec).
- [x] Readiness score dropped from the app (12 Dec).
- [x] RPE is whole numbers, 6 to 10; no half steps (12 Dec).
- [x] No tonnage in the app (12 Dec).
- [x] Wearables: Apple Health only, no direct Whoop, Oura or Garmin
      connection (12 Dec).

### iOS shell

- [x] `apps/ios` with a thin Xcode project and `Packages/TopsetKit`, one
      target per layer and feature.
- [x] Swift 6 strict concurrency, warnings as errors.
- [x] `pnpm ios:build` and `pnpm ios:test`.
- [x] `apps/ios/AGENTS.md`.

### Training math

- [x] `packages/training`: e1RM, volume, readiness, progression, with shared
      JSON fixtures (136 tests).

### Siri, Shortcuts and Control Center

- [x] 🤖 App Shortcuts: start today's workout, log the next set as
      planned, start or skip rest.
- [x] 🤖 Control Center controls, which the Action button can use too, for
      starting a workout and logging the next set.

### Exercise catalog

- [x] `packages/catalog`: 332 exercises, regenerated and checked by `verify`.

### Monorepo

- [x] pnpm workspaces, Turborepo, `pnpm verify`, Node 24 via `.nvmrc`.

### Formatting

- [x] oxfmt inside `pnpm verify`.

### Schema

- [x] `packages/schema`: Zod schemas for every entity on the Data & MCP
      contracts page and all 18 MCP tools, typed ids, fixtures that parse and
      fixtures that must fail.
- [x] `pnpm gen` writes `openapi.json` and `mcp-tools.json`; `gen:check`
      runs inside `verify`.

### Roadmap

- [x] This file.

### CI on Linux

- [x] 🤖 GitHub Actions workflow that runs `pnpm verify` on every pull request
      and on `main`.
- [x] 🤖 Node from `.nvmrc`, pnpm from `packageManager`, Turborepo cache.
- [x] 🤖 Python 3 available for the catalog check.
