import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter throwing a ball to a friend: the one being added, or an open
/// place for whoever is next. It goes at the largest text sizes, where the
/// words need the room.
struct TrainingTogether: View {
    struct Friend: Equatable {
        let id: String
        let name: String
        var color: PlateColor = .red
    }

    /// None keeps the place open; one who came with others has them beside their face.
    private let friends: [Friend]
    private let isOverButton: Bool

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var athletes: [Athlete]

    init(friend: Friend? = nil) { self.init(friends: friend.map { [$0] } ?? [], isOverButton: false) }

    /// - Parameter isOverButton: it is a card's picture, with room of its own at every text size.
    init(friends: [Friend], isOverButton: Bool) {
        self.friends = friends
        self.isOverButton = isOverButton
    }

    var body: some View {
        if isOverButton || !typeSize.isAccessibilitySize {
            BallPass(isOpen: friends.isEmpty, light: TrailLight(at: .now), isOverButton: isOverButton) { person, size in
                switch person {
                case .me:
                    FriendFace(id: "me", name: athletes.first?.displayName ?? "", me: true, size: size, color: .blue)
                case .friend:
                    if let friend = friends.first {
                        FriendFace(id: friend.id, name: friend.name, size: size, color: friend.color)
                            .overlay { if friends.count > 1 { second(friends[1], size: size) } }
                    }
                }
            }
        }
    }

    /// Beside the first face, over the edge of its pin.
    private func second(_ friend: Friend, size: CGFloat) -> some View {
        FriendFace(id: friend.id, name: friend.name, size: size, color: friend.color)
            .overlay { Circle().stroke(.white, lineWidth: 3) }
            .offset(x: size * 0.75, y: size * 0.05)
    }
}
