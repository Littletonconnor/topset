# Stand-ins for Apple's frameworks

SwiftUI, SwiftData, HealthKit and the rest of Apple's frameworks exist only on a Mac. This folder declares the parts of them that Topset uses, one folder per module, so that Linux compiles the whole iPhone app with the real Swift compiler and runs most of its tests. A mistake that used to wait for a Mac fails in `pnpm verify` instead.

The app never ships with any of this. Xcode doesn't know the folder exists.

## How it runs

`pnpm swift:test` runs [`scripts/linux.sh`](../scripts/linux.sh). It writes a package into `apps/ios/build/kit` from TopsetKit's own `Package.swift`, so a new target, a moved file or a changed compiler setting is picked up with nothing to update here. Then it builds every target with warnings as errors, including the widgets, the Apple Watch app and the UI tests, and runs the unit tests: today, then as if on the coming Sunday and on the last day of the month, because a test that only fails at a week's edge passes today and breaks main later. `TOPSET_DAYS_AHEAD=5 pnpm swift:test` starts from another day.

`pnpm check <file.swift>` compiles only the target that owns the file, or runs its tests if it is a test.

## When a build says an Apple API doesn't exist

If the API is real, add its declaration to the module's folder under `Sources/`. Copy the signature from Apple's documentation, with its actor isolation, `Sendable` and deprecation. A new module is a new folder.

- **A body that does nothing is fine** for something that only draws, such as a view modifier.
- **Make it work** when a test depends on the result. SwiftData keeps models in memory, for example, and `ImageRenderer` returns a picture of the right size with nothing in it.
- **Say what Apple's documentation says.** A declaration that allows more than Apple does lets a broken build through, and one that allows less refuses good code. When a macOS build finds an error Linux missed, correct the declaration in the same change.
- **Be stricter on purpose** only where Apple's declaration lets a crash through, with a comment. `UIColor(dynamicProvider:)` takes a `@Sendable` closure here, because iOS calls it off the main thread and a closure tied to the main thread crashes the app.

Names are Apple's, not ours, so SwiftLint skips this folder and its own [`.swift-format`](.swift-format) turns off the naming rules.

## Tests that need a Mac

[`mac-only-tests.txt`](mac-only-tests.txt) lists each test Linux skips and the framework it needs, such as a drawn picture or a database file on disk. The list fails `pnpm check:repo` when a test in it no longer exists. Tests that measure the speed of the app's screens and storage are skipped without a line, because the stand-ins' speed says nothing about Apple's.

## What only a Mac proves

- How anything looks, and that a component still matches its picture.
- How Apple's frameworks behave: SwiftData on disk, HealthKit, gestures and VoiceOver.
- The Xcode project, entitlements, signing and the asset catalog.
- That the compiler can work out a long expression in time, which depends on Apple's full set of overloads.
