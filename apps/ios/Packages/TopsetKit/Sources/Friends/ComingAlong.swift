import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter on the trail with someone coming along: the friend being
/// added, who walks up to them as it opens, or an open place for whoever is next.
/// It goes at the largest text sizes, where the words need the room.
struct ComingAlong: View {
    struct Friend: Equatable {
        let id: String
        let name: String
        var color: PlateColor = .red
    }

    /// Nil draws the open place.
    var friend: Friend?
    var faceSize: CGFloat = 48

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var athletes: [Athlete]
    @State private var arrived = false

    var body: some View {
        if !typeSize.isAccessibilitySize {
            TrailStrip(
                walkers: [
                    TrailWalker(id: Self.me, metres: 1300), TrailWalker(id: Self.next, metres: arrived ? 2500 : 4000),
                ], me: Self.me, light: TrailLight(at: .now), faceSize: faceSize
            ) { walker in
                if walker.id == Self.me {
                    FriendFace(
                        id: Self.me, name: athletes.first?.displayName ?? "", me: true, size: faceSize, color: .blue)
                } else if let friend {
                    FriendFace(id: friend.id, name: friend.name, size: faceSize, color: friend.color)
                } else {
                    openPlace
                }
            }
            .onAppear { arrived = true }
        }
    }

    private static let me = "me"
    private static let next = "next"

    private var openPlace: some View {
        Image(systemName: "plus")
            .font(.topsetTitle3)
            .inFixedShape()
            .foregroundStyle(Palette.accent)
            .frame(width: faceSize, height: faceSize)
            .overlay {
                Circle().strokeBorder(Palette.accent, style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
            }
    }
}
