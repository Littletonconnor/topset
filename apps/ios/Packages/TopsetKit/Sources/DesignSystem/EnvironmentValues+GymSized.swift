import SwiftUI

extension EnvironmentValues {
    /// Whether controls take the live workout's gym-sized tap targets
    /// (`HitTarget.gym` and `HitTarget.primary`). Off everywhere else, where
    /// a full-width button is `HitTarget.button` tall, as iOS's own are.
    @Entry public var gymSized = false
}

extension View {
    /// Gives every control below the live workout's large tap targets, for
    /// sweaty hands at arm's length. Set once, at the live workout's root.
    public func gymSized() -> some View {
        environment(\.gymSized, true)
    }
}
