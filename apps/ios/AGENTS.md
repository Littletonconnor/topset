# Topset iOS

The iPhone app: SwiftUI, SwiftData, iOS 26 and later, iPhone only. Light and
dark mode, design direction A "Instrument" (black, one iOS blue accent, solid
cards, glass only on floating controls), quiet and native (RFC 0026). Layout and import rules come from
`rfc/0002-architecture.md`; read it before adding a target.

## Done

`pnpm verify` from the repo root runs this package's `verify`: SwiftLint, the
generated-file check, the whole app compiled and tested against stand-ins for Apple's frameworks (`scripts/linux.sh`,
`StandIns/README.md`), then on a Mac one build of the app and every TopsetKit test on an
iPhone simulator, with warnings as errors. Without Xcode that step prints a
skip line, so how a screen looks and what Apple's frameworks do is proven only by the iOS workflow in
macOS CI, which takes no screenshots. Run by hand (Actions › iOS › Run workflow),
it uploads light and dark shots of every screen; `Packages/TopsetKit/Sources/Store/ScreenTour.swift`
names them and `scripts/xcode.sh screenshots` takes them. The `flows` label on a pull request (or the same hand run) photographs every screen, scrolled through, and every screen one tap from it, plus the main ones on an iPhone Duo (`TopsetUITests/FlowTourTests.swift`, `scripts/xcode.sh flows`), printed into the `flows` jobs' logs. Add it only when Connor asks: a screen change is shown by redrawing its frame on the design canvas from the Swift, never by photographing the app. The `store` label does the same for the five App Store screenshots (`scripts/xcode.sh store`). `scripts/xcode.sh month` lives four weeks against the real API with a signal that drops (`TopsetUITests/LiveMonthTests.swift`); `scripts/xcode.sh lifters` has copies of the test lifters sign out, change phones and fill one up (`LifterChecksTests.swift`); `scripts/xcode.sh night` plays lifters at the edges every night and keeps every screen (`NightLiftersTests.swift`). The `testflight` label on a pull request uploads
its build to TestFlight (`.github/workflows/testflight.yml`); add it only when Connor asks for a build. Main uploads itself when the app changes (`testflight-auto.yml`).

- `pnpm --filter @topset/ios test`: one build of the app and every test, then
  the tests. The Topset scheme lists each test target (`check:repo`).
- `pnpm --filter @topset/ios build`: the app alone.
- `pnpm swift:test`: every target compiled and tested on Linux, in the
  `swift` Docker image named by `.swift-version`. An Apple API it says is missing goes in `StandIns/Sources/`.
- `pnpm check <file.swift>`: swift-format and SwiftLint on one file, then
  its target compiled on Linux, or its test target run.

## Layout

- `Topset.xcworkspace`: the project and `TopsetKit`; open and build this.
- `Topset.xcodeproj`: the app, the widget extension, the share extension and the Watch app. Their `Topset/`,
  `TopsetWidgets/`, `TopsetShare/` and `TopsetWatch/` folders are synchronized groups, so adding a file there never
  edits `project.pbxproj`.
- `Topset/`: `@main`, assets, entitlements and Siri's phrases (`TopsetShortcuts`). Nothing else goes here.
- `TopsetWidgets/`: the extension's `@main` widget bundle, Info.plist and entitlements. Widget code lives in the
  `Widgets` target.
- `TopsetShare/`: the share extension's view controller, Info.plist and entitlements. It saves a shared export to the
  App Group through `SharedImport` and shows what `HistoryFiles` reads in it; the app imports it on its next foreground.
- `TopsetWatch/`: the Watch app's `@main`, assets, Info.plist and entitlements. `TopsetWatchFace/` is its extension for
  the complication in `WatchFace`.
- `Packages/TopsetKit/`: all app code, one target per layer and feature.

Targets, bottom up. Imports only point down.

- `Training`, `Contracts`, `APIClient`: plain Swift with no Apple-only frameworks, so they need no stand-ins on Linux.
  `Training` is the math from `packages/training` and runs its JSON fixtures; `Contracts` is the wire format from
  `packages/schema`; `APIClient` makes the HTTP calls.
- `HistoryFiles`: reads other apps' exports, apart from `Store` so the share extension can without the database.
- `DesignSystem`: tokens (`Palette`, `Space`, `Radius`, `HitTarget`, number styles), shared components (`Card`,
  `CardButton`, `PrimaryButton`) and the exercise drawings. Imports nothing in the package. For the largest text use
  `SideBySide` (stacks), `FigureRow`, `maxLines` (drops the limit) and `inFixedShape` (caps growth).
- `Store`: SwiftData models, the bundled catalog, `WorkoutLog` (every write a screen makes), the outbox and sync, and
  `MembershipService` (the free week and paying, off until `isAsked`). The only target that may import `APIClient`. It is nonisolated by default so the sync actor can use the models; types
  that screens call are marked `@MainActor`.
- `Home`, `Logging`, `Onboarding`, `Programs`, `History`, `Settings`: one target per feature. Features never import
  each other. To open another feature's screen, a feature calls its route closure (see `HomeRoute`) and `AppFeature`
  decides what opens.
- `Activities`: the Live Activity's state and button, the intents Siri and the controls run, the widgets' JSON snapshot
  in the App Group, exports waiting from the share extension, and `topset://` deep links. Shared by the app and both
  extensions, which never open the database.
- `Health`: the only target that imports HealthKit. Only `AppFeature` imports it.
- `Widgets`: the widgets, the Control Center controls and the Live Activity's views. Only the widget extension imports
  it.
- `WatchSync`: what the phone and the Watch say to each other: the copy of the workout and the numbered commands that
  change it. Plain Swift, tested on Linux. The phone keeps the workout; the Watch keeps its commands until the phone
  has them, so a set logged out of range is never lost.
- `Watch`: the Watch app's screens and heart rate. Only `TopsetWatch/` imports it, and it builds for watchOS alone, so
  put logic worth a test in `WatchSync`.
- `AppFeature`: onboarding gate, tab bar, the live workout cover, and `AppScene`, which opens the database, starts sync
  and Health. The app target imports only this.

The `Generated` folders hold code `pnpm gen` writes: the route table in
`APIClient` (from `packages/schema/src/routes.ts`) and `Tokens.swift` in `DesignSystem` (from
`packages/tokens/tokens.json`). Edit the source and run `pnpm gen`.
`Packages/APITypes` holds types generated from `openapi.json` for one test that Linux runs; the app never compiles them.

## Rules

- Every tap writes to the local store and the screen updates from that write.
  No screen waits on the network, and features show no spinners. The
  exceptions are named in RFC 0008 (signing in is one) and use `StackLoader`.
- Nothing of the lifter's lives only on the phone. A name saved in `UserDefaults` or `@AppStorage` goes in the lists in `Packages/TopsetKit/Sources/Store/KeptKeys.swift`; `pnpm check:repo` fails without it.
- Use system components (`TabView`, `NavigationStack`, `Form`, sheets,
  `.glassProminent`) before drawing custom ones, because they bring Dynamic
  Type, VoiceOver, dark mode and Liquid Glass for free.
- Colours, spacing, radii and hit targets come from the generated tokens
  (`Palette`, `Space`, `Radius`, `HitTarget`) only; gym-sized targets come from `.gymSized()`, set once by the live workout. Blue (`accent`) is a fill, always with
  `onAccent` ink; blue text is `accentText`, only on what taps (`.tint` in a Button label), and on the cue a moving lifter is on.
  One blue action per screen, in the bottom third (`PrimaryButton` in a `.safeAreaBar`).
- Copy is part of the design (`rfc/0020-voice-and-tone.md`). Describe a
  feature by what the lifter can do or gets ("Claude drafts a program from
  your training"), because a sentence about what Topset lacks answers a
  question nobody asked. A negative is only for a promise about their data
  ("It can never change a logged set"). Titles and buttons say what happens;
  supporting text is outcome first, at most two short sentences. What a term or rule means is an `InfoTopic` behind `InfoHeader`, written once (RFC 0019 parts 1 to 4); a footer keeps only consequences, errors and live values. Name the connected AI, write for the lifter with no
  AI first, and set tone by the moment: terse mid-workout, plain in errors.
  Cut any sentence the lifter would act the same without: time estimates, what the screen does by itself, hedges, reassurance. Training copy reads as an expert strength coach wrote it: exact terms, the reason behind each rule, figures that match the math (RFC 0020 part 3). `pnpm check:repo` catches "there's no", "we", hype, exclamation marks, "about a minute", "by itself", "often" and "something went wrong".
- Loads are pounds in the store and the lifter's unit on screen. Show one
  with `loadLabel` or `loadText` (Training), read a typed one with
  `typedLoad`, and label a column with `WeightUnit.current.symbol`. Lists of
  bars, plates and steps come from `WeightUnit.current`. SwiftLint fails on
  a hard-coded `lb` or `kg`.
- Every card and button comes from DesignSystem, as the canvas's Design system page draws them: `Card` (`.hero`
  once, first), `EmptyCard`, `ProposalCard` for every AI draft, `Notice`, `.cardSurface()`; what sits inside one
  gets no tile of its own (`StatFigure`). Dock: `PrimaryButton`/`SecondaryButton`; card or sheet: `CardButton`; row:
  a pill. Markers never tap. SwiftLint fails on a hand-drawn card surface. A new best shows only as `NewBestMark`
  (the gold star, or a gold pill on a picture); `Badge` is grey. A pushed page that draws its own title puts `.titleOnScroll(name)` on its scroll
  view, so the name moves into the bar as the page scrolls. A tab or cover takes `.pageWidth()`: one column on a wide display.
- A screen's, card's or row's occasional actions go behind one ⋯ button,
  `MoreMenu` (`.toolbar` beside the close button, `.inline` on a card or row
  title), never a button that says "More" (RFC 0019, part 6). Rows and repeated
  cards offer the same menu on long press. SwiftLint fails on any other ⋯ or
  "More" button.
- Type is quiet: titles bold, labels semibold or regular in sentence case, heavy only in the `xl` and
  `hero` number styles. Icons are SF Symbols (`systemImage:`, `Image(systemName:)`); pictures of
  Topset's own (`LiftScene`, `WeightScene`, `WeightBar`, `GymWeight`, `LoadedPin`, `LoadedBar`, the trail) each show the lifter's data, one to a screen (what waits on the lifter is a `WaitingCard`, cards to swipe stand on a `CardShelf`, each with its own). A page a lifter comes back to opens on a full-width sky of its own data: `SkyPage` with a `SkyHeader` and a `HeaderPicture` (lifts, a day’s lifter each, a loaded or bent bar, an empty one on its rack, goal pins, pins with a plate for each thing done, sets on a sleeve, nights, weeks of cardio, a kettlebell rack, a rack of days or of the plates each lift gained, a lift's plates, or the lifter's own `OwnKit`: a scale, a tape, a gym's kit, its dumbbells or plates), or a lift's own `LoadPins`, `SkyWords` for its one big line; pages tapped through are a `SkyTour`. It names its days, people and numbers on the things drawn, never in a line under them. Any other new page or sheet without a picture opens with `SceneCard` (`SceneSection` in a form): the lift it is about and its first fact, never its title again. With no fact to say there, it has no picture: Sounds, Export, Your data, All programs, Change log, Undo, Weights, rest and effort, the rest timer. A lift moves only on How to do it and the Guide's practice card (`LiftMotion`, one file a drawing in `Packages/TopsetKit/Sources/DesignSystem/LiftMotions/`): two reps, again on a tap, still with Reduce Motion. Every word reads at 4.5:1 on what is behind it: over a picture's sky words and controls take `.onSky(light)`, on its near hills or meadow `.onGround(light)`, on the ground white, and never on the plate (RFC 0026, part 4). SwiftLint's `quiet_type`, `sentence_case`, `sf_symbols` and `words_on_sky` fail otherwise.
- Numbers use `.numberStyle(_:)` so digits are tabular and do not jitter.
- Motion comes from the `Motion` tokens through `.motion(_:value:)`,
  `Motion.animate` or `.motionTransition`, which apply Reduce Motion
  (RFC 0008, part 7). Something that changes shape stays one view; never
  swap two copies of it with a fade. Icons and checks sit in fixed frames.
  SwiftLint fails on a raw `withAnimation`, `.animation` or `.transition`.
- UI targets default to the main actor. Work that must leave it (sync,
  imports, chart aggregation) is marked `nonisolated` or lives in an actor.
- A caught failure that should never happen calls `Diagnostics.report(error, area:)`; a fetch, save, encode or decode
  the code can carry on without is `Diagnostics.attempt { try … }`, which reports and answers nil. A step a person
  would describe (a sync ran) calls `Diagnostics.note`; one the lifter waits for calls `Diagnostics.timing` with its
  budget. A page pushed in a tab takes `.timed(as:)`, which times it and names it when `SlowWatch` sees the screen
  freeze. Messages are fixed phrases, values go in typed attributes: counts, durations and code-defined names, never
  loads, reps, exercise names or ids (RFC 0015, part 4). `pnpm check:repo` fails on a catch-all `catch` in Store or
  any target that imports it unless it reports, throws, hands `error` on or shows it, on `try?` where a failure is
  never normal, and on a note key naming lifter data.
- No force unwraps, `try!`, `as!` or `@unchecked Sendable`. A failure the app
  cannot recover from is a `fatalError` with the cause, at the top level only.
- Files are named after the type they define (`Goal+Text.swift` for an
  extension). Tests mirror sources:
  `Packages/TopsetKit/Sources/Store/TopsetStore.swift` is tested by
  `Packages/TopsetKit/Tests/StoreTests/TopsetStoreTests.swift`;
  `pnpm check:repo` fails on a test file with no source. Test behaviour, not
  view trees.
- Lint findings are fixed in the code. `.swiftlint.yml` names every rule; an
  exception is a named `excluded` path there, counted in
  `scripts/ratchets.json`.
- Pass a closure, not a method reference, where SwiftUI wants a `@Sendable`
  function such as a `Binding` setter: Swift 6.3.3 crashes compiling the
  method reference.
- A new target gets an entry in `Package.swift` and a matching test target;
  the manifest's loop applies the shared compiler settings to it.
