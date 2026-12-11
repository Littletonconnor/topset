# Topset iOS

The iPhone app: SwiftUI, SwiftData, iOS 26 and later, iPhone only. Light and
dark mode, design direction A "Instrument" (black, one volt accent, solid
cards, glass only on floating controls). Layout and import rules come from
`rfc/0002-architecture.md`; read it before adding a target.

## Done

`pnpm verify` from the repo root runs this package's `verify`: every TopsetKit
test on an iPhone simulator with warnings as errors, then a build of the app.
Without Xcode it prints a skip line and passes, so a Linux change to Swift is
proven only by macOS CI.

- `pnpm --filter @topset/ios test`: TopsetKit tests only (Swift Testing).
- `pnpm --filter @topset/ios build`: the app.

## Layout

- `Topset.xcodeproj`: the app target only. Its `Topset/` folder is a
  synchronized group, so adding a file there never edits `project.pbxproj`.
- `Topset/`: `@main` and assets. Nothing else goes here.
- `Packages/TopsetKit/`: all app code, one target per layer and feature.

Targets, bottom up. Imports only point down.

- `DesignSystem`: tokens (`Palette`, `Space`, `Radius`, `HitTarget`, number
  styles) and shared components (`Card`, `PrimaryButton`). Imports nothing in
  the package.
- `Store`: the SwiftData container. Later the outbox and sync, and the only
  target that may reach the network.
- `Home`, `Programs`, `History`, `Settings`: one target per feature. Features
  never import each other. To open another feature's screen, a feature calls
  its route closure (see `HomeRoute`) and `AppFeature` decides what opens.
- `AppFeature`: the tab bar, navigation, and `AppScene`, which opens the
  database. The app target imports only this.

## Rules

- Every tap writes to the local store and the screen updates from that write.
  No screen waits on the network, and features show no spinners.
- Use system components (`TabView`, `NavigationStack`, `Form`, sheets,
  `.glassProminent`) before drawing custom ones, because they bring Dynamic
  Type, VoiceOver, dark mode and Liquid Glass for free.
- Colours come from `Palette` only. Volt (`accent`) is a fill, always with
  `onAccent` ink; volt as text or a line is `accentText`. One volt action per
  screen, in the bottom third (`PrimaryButton` in a `.safeAreaBar`).
- Numbers use `.numberStyle(_:)` so digits are tabular and do not jitter.
- UI targets default to the main actor. Work that must leave it (sync,
  imports, chart aggregation) is marked `nonisolated` or lives in an actor.
- No force unwraps, `try!`, `as!` or `@unchecked Sendable`. A failure the app
  cannot recover from is a `fatalError` with the cause, at the top level only.
- Tests mirror sources: `Packages/TopsetKit/Sources/Store/TopsetStore.swift`
  is tested by `Packages/TopsetKit/Tests/StoreTests/TopsetStoreTests.swift`;
  `pnpm check:repo` fails on a test file with no source. Test behaviour, not
  view trees.
- `Palette.swift` mirrors the design system's `tokens.json` by hand until
  a tokens package generates it; keep names and values identical.
- A new target gets an entry in `Package.swift` and a matching test target;
  the manifest's loop applies the shared compiler settings to it.
