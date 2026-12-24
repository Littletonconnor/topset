import SwiftUI

extension EnvironmentValues {
    /// Whether a workout or cardio under way rides in the bar at the foot of
    /// the tabs. That bar is the way back to it, so a page leaves out its own
    /// Start meanwhile.
    @Entry public var liveBarShown = false
}
