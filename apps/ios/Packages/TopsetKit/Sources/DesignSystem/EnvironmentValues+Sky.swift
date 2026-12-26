import SwiftUI

extension EnvironmentValues {
    /// The time the tabs were last brought up to date, which the pictures on
    /// them take their light from. A picture whose own values stay the same is
    /// drawn again when this moves, so last night's sky isn't there in the morning.
    @Entry public var skyTime: Date?
}
