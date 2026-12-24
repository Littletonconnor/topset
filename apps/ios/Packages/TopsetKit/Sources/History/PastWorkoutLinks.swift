import Store
import SwiftUI

/// What a past workout opens from other features; `AppFeature` builds them, so
/// features never depend on each other.
public struct PastWorkoutLinks {
    /// Its share card.
    let share: (ShareMoment) -> AnyView
    /// Edit sets: every number of the workout on the workout's own keypad.
    let edit: (Workout) -> AnyView

    public init(share: @escaping (ShareMoment) -> AnyView, edit: @escaping (Workout) -> AnyView) {
        self.share = share
        self.edit = edit
    }

    /// Previews and tests: the links open nothing.
    public static let none = PastWorkoutLinks(share: { _ in AnyView(EmptyView()) }, edit: { _ in AnyView(EmptyView()) })
}
