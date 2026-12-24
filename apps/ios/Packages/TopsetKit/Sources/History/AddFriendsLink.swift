import SwiftUI

/// How a lift's rack opens the sheet that adds a friend, which another
/// feature owns: the app sets it where that sheet can lead on to signing in.
public struct AddFriendsLink {
    let sheet: () -> AnyView

    public init(sheet: @escaping () -> AnyView) { self.sheet = sheet }
}

extension EnvironmentValues {
    /// Nil where the rack shouldn't offer it, as in a workout.
    @Entry public var addFriendsLink: AddFriendsLink?
}
