import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter and a friend under one bar: the friend being added, or an open
/// place for whoever is next. It goes at the largest text sizes, where the
/// words need the room.
struct TrainingTogether: View {
    struct Friend: Equatable {
        let id: String
        let name: String
        var color: PlateColor = .red
    }

    /// Nil keeps the place open.
    var friend: Friend?

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var athletes: [Athlete]

    var body: some View {
        if !typeSize.isAccessibilitySize {
            PartnerLift(friend: friend?.color, light: TrailLight(at: .now)) { person, size in
                switch person {
                case .me:
                    FriendFace(id: "me", name: athletes.first?.displayName ?? "", me: true, size: size, color: .blue)
                case .friend:
                    if let friend {
                        FriendFace(id: friend.id, name: friend.name, size: size, color: friend.color)
                    }
                }
            }
        }
    }
}
