import Contracts
import DesignSystem
import Store
import SwiftUI

/// Whom to race: a row of faces to tap, and a link for someone not here yet.
struct RaceFriendPicker: View {
    let friends: [FriendRecord]
    let colors: [String: PlateColor]
    @Binding var picked: String?
    let onInvite: () -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s4) {
                ForEach(friends) { friend in
                    face(FriendsText.firstName(friend.displayName), picked: friend.athleteID == picked) {
                        picked = friend.athleteID
                    } picture: {
                        FriendFace(
                            id: friend.athleteID, name: friend.displayName, size: 56,
                            color: colors[friend.athleteID])
                    }
                }
                face(String(localized: "Link"), picked: false) {
                    onInvite()
                } picture: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.topsetTitle3)
                        .inFixedShape()
                        .foregroundStyle(Palette.accent)
                        .frame(width: 56, height: 56)
                        .background(Palette.fillControl, in: .circle)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
        }
        .scrollIndicators(.hidden)
    }

    private func face(
        _ name: String, picked: Bool, action: @escaping () -> Void, @ViewBuilder picture: () -> some View
    ) -> some View {
        Button(action: action) {
            VStack(spacing: Space.s2) {
                picture()
                    .padding(Space.s1)
                    .overlay { if picked { Circle().strokeBorder(Palette.accent, lineWidth: 3) } }
                Text(verbatim: name)
                    .font(.topsetFootnote)
                    .foregroundStyle(picked ? Palette.ink : Palette.ink2)
                    .maxLines(1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}
