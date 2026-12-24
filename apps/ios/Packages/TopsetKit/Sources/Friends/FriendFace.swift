import Contracts
import DesignSystem
import SwiftUI

/// A person on the Friends screens: their photo while they show it to
/// friends, and until then their initial on a grey circle. Someone in the same
/// challenge who isn't a friend shows an initial.
struct FriendFace: View {
    @Environment(\.friendPhotos) private var photos
    /// Their athlete id.
    let id: String
    let name: String
    var me = false
    var size: CGFloat = 40
    /// Their colour on the bar and the trail: a ring round the photo, and the initial's own circle.
    /// Black takes a grey ring, or it is lost on a dark card.
    var color: PlateColor?

    var body: some View {
        picture.overlay {
            if let color {
                Circle().strokeBorder(color == .black ? Palette.ink3 : color.fill, lineWidth: max(2, size / 14))
            }
        }
    }

    @ViewBuilder
    private var picture: some View {
        if me {
            ProfileAvatar(size: size) { initial }
        } else if let photo = photos[id] {
            photo.resizable().scaledToFill().frame(width: size, height: size).clipShape(.circle)
                .accessibilityHidden(true)
        } else {
            initial
        }
    }

    private var initial: some View {
        Text(verbatim: FriendsText.initial(name))
            .font(size < 32 ? .topsetLabel : .topsetHeadline)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .foregroundStyle(color?.ink ?? Palette.ink)
            .frame(width: size, height: size)
            .background(color?.fill ?? Palette.fillControlStrong, in: .circle)
            .accessibilityHidden(true)
    }
}

/// Up to three faces, overlapped, for who cheered a workout.
struct FaceStack: View {
    let people: [CheererRecord]
    var meID: String?
    var size: CGFloat = 22
    /// What they sit on, drawn as the gap between them.
    var ring: Color = Palette.surface1
    /// Each person's colour by athlete id, so an initial wears the same one as on the bar and the trail.
    var colors: [String: PlateColor] = [:]

    var body: some View {
        HStack(spacing: -size / 3) {
            ForEach(people.prefix(3), id: \.athleteID) { person in
                FriendFace(
                    id: person.athleteID, name: person.displayName, me: person.athleteID == meID, size: size,
                    color: colors[person.athleteID]
                )
                .overlay(Circle().stroke(ring, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}
