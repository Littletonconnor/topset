import Activities
import AppIntents
import SwiftUI
import WidgetKit

/// Start workout in Control Center, on the Lock Screen or on the Action
/// button: opens today's workout, started, or the one running.
public struct StartWorkoutControl: ControlWidget {
    public static let kind = "start-workout"

    public init() {}

    public var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: StartWorkoutIntent()) {
                Label("Start workout", systemImage: "dumbbell.fill")
            }
        }
        .displayName("Start workout")
        .description("Opens today's workout, started and ready to log.")
    }
}
