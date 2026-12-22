import Activities
import AppIntents
import SwiftUI
import WidgetKit

/// Log next set in Control Center, on the Lock Screen or on the Action
/// button: logs the set as planned and starts the rest, with the app closed.
public struct LogSetControl: ControlWidget {
    public static let kind = "log-set"

    public init() {}

    public var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: LogSetIntent()) {
                Label("Log next set", systemImage: "checkmark.circle.fill")
            }
        }
        .displayName("Log next set")
        .description("Logs the next set of your workout as planned and starts your rest.")
    }
}
