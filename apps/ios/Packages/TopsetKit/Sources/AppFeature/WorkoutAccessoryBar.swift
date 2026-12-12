import Logging
import Store
import SwiftUI

/// Puts the closed workout above the tab bar on every tab. Only iOS versions
/// with `tabViewBottomAccessory(isEnabled:)` can hide it again in place; on
/// older ones it stays off and Home's "Workout still open" card is the way back.
struct WorkoutAccessoryBar: ViewModifier {
    let workout: Workout?
    let athlete: Athlete?
    let onOpen: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: workout != nil) {
                if let workout {
                    WorkoutAccessory(workout: workout, athlete: athlete, onOpen: onOpen)
                }
            }
        } else {
            content
        }
    }
}
