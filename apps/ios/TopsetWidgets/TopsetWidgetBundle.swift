import AppIntents
import SwiftUI
import WidgetKit
import Widgets

/// The widget extension's entry point. All widget code lives in
/// `Packages/TopsetKit/Sources/Widgets`.
@main
struct TopsetWidgetBundle: WidgetBundle {
    /// Crashes in a widget or the Live Activity reach Sentry, like the app's.
    init() {
        WidgetCrashReporting.start()
    }

    var body: some Widget {
        TodayWidget()
        WeekWidget()
        LiftWidget()
        WorkoutLiveActivity()
        RunLiveActivity()
    }
}

/// Tells the system about the intents declared in the package: Edit Widget's
/// lift picker and the Live Activity's buttons.
struct TopsetWidgetsIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [WidgetsIntents.self] }
}
