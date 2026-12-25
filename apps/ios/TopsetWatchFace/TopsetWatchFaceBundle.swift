import SwiftUI
import WatchFace
import WidgetKit

/// The Watch face extension's entry point. Its complication lives in
/// `Packages/TopsetKit/Sources/WatchFace`.
@main
struct TopsetWatchFaceBundle: WidgetBundle {
    var body: some Widget {
        TodayComplication()
    }
}
