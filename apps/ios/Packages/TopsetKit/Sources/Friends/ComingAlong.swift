import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter on the trail with a friend they ran or walked with, who comes
/// up to them as it opens.
/// It goes at the largest text sizes, where the words need the room.
struct ComingAlong: View {
    struct Friend: Equatable {
        let id: String
        let name: String
        var color: PlateColor = .red
    }

    let friend: Friend

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var athletes: [Athlete]
    @State private var arrived = false

    var body: some View {
        if !typeSize.isAccessibilitySize {
            TrailStrip(
                walkers: [
                    TrailWalker(id: Self.me, metres: 1300), TrailWalker(id: Self.next, metres: arrived ? 2500 : 4000),
                ], me: Self.me, light: TrailLight(at: .now), faceSize: Self.faceSize
            ) { walker in
                if walker.id == Self.me {
                    FriendFace(
                        id: Self.me, name: athletes.first?.displayName ?? "", me: true, size: Self.faceSize,
                        color: .blue)
                } else {
                    FriendFace(id: friend.id, name: friend.name, size: Self.faceSize, color: friend.color)
                }
            }
            .onAppear { arrived = true }
        }
    }

    private static let faceSize: CGFloat = 40
    private static let me = "me"
    private static let next = "next"
}
