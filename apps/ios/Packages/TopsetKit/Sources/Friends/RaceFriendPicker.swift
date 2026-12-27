import Contracts
import DesignSystem
import Store
import SwiftUI

/// Whom to challenge: a row of faces to tap, one or, for a group, several, and a link for
/// someone not here yet. In a group every face has a check, so it is plain that more than one can be in it.
struct RaceFriendPicker: View {
    let friends: [FriendRecord]
    let colors: [String: PlateColor]
    /// The friends in it, in the order they were tapped.
    @Binding var picked: [String]
    /// Several can be in it.
    let isGroup: Bool
    let onInvite: () -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Space.s4) {
                ForEach(friends) { friend in
                    let isPicked = picked.contains(friend.athleteID)
                    face(FriendsText.firstName(friend.displayName), picked: isPicked) {
                        tap(friend.athleteID)
                    } picture: {
                        FriendFace(
                            id: friend.athleteID, name: friend.displayName, size: 56,
                            color: colors[friend.athleteID]
                        )
                        .overlay { if isPicked { ring } }
                        // Over the ring, which would otherwise paint across the tick.
                        .overlay(alignment: .bottomTrailing) { if isGroup { check(isPicked) } }
                    }
                    .disabled(isGroup && !isPicked && picked.count == Race.mostFriends)
                }
                face(String(localized: "Invite"), picked: false) {
                    onInvite()
                } picture: {
                    Image(systemName: "plus")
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

    private func tap(_ id: String) {
        guard isGroup else {
            picked = [id]
            return
        }
        if let place = picked.firstIndex(of: id) { picked.remove(at: place) } else { picked.append(id) }
    }

    /// Just outside the face, in the space `face` leaves around it.
    private var ring: some View {
        Circle().strokeBorder(Palette.accent, lineWidth: 3).padding(-Space.s1)
    }

    private func check(_ isPicked: Bool) -> some View {
        Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
            .font(.topsetTitle3)
            .inFixedShape()
            .foregroundStyle(isPicked ? Palette.onAccent : Palette.ink3, isPicked ? Palette.accent : Palette.ink3)
            .background(Palette.bg, in: .circle)
            .offset(x: Space.s1, y: Space.s1)
            .accessibilityHidden(true)
    }

    private func face(
        _ name: String, picked: Bool, action: @escaping () -> Void, @ViewBuilder picture: () -> some View
    ) -> some View {
        Button(action: action) {
            VStack(spacing: Space.s2) {
                picture().padding(Space.s1)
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
