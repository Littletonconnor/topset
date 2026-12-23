import Contracts
import DesignSystem
import SwiftUI

/// The top of a friend's page: them in the landscape on the lift they did
/// last, with their face and how long you have been friends over the sky.
struct FriendPageHeader: View {
    let friend: FriendRecord
    /// "Friends since September", and your record against them.
    let lines: [String]
    let exerciseID: String
    let color: PlateColor?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            words(ink: Palette.ink, quiet: Palette.ink2)
        } else {
            let light = TrailLight(at: .now)
            LiftScene(exerciseID, light: light, across: 0.76, share: 0.86)
                .frame(height: 216)
                .overlay(alignment: .topLeading) {
                    words(ink: light.ink, quiet: light.ink).frame(maxWidth: 210, alignment: .leading).padding(Space.s4)
                }
                .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    private func words(ink: Color, quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            FriendFace(id: friend.athleteID, name: friend.displayName, size: 64, color: color)
            Text(verbatim: friend.displayName).font(.topsetTitle1).foregroundStyle(ink)
            if !lines.isEmpty {
                Text(verbatim: lines.joined(separator: "\n")).font(.topsetFootnote).foregroundStyle(quiet)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A friend's own week: their plates on their own bar, and how far they have walked and run.
struct FriendWeekCard: View {
    let side: Race.Side

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WeekLoadBar(plates: side.plates, planned: side.planned)
            if side.metres > 0 {
                Label("\(FriendsText.distance(side.metres)) walked and run", systemImage: "figure.walk")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .padding([.horizontal, .bottom], Space.s4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.spoken(side)))
    }

    /// "2 of 4 workouts this week. 3.1 mi walked and run."
    static func spoken(_ side: Race.Side) -> String {
        let bar = String(localized: "\(side.done) of \(side.planned) workouts this week.")
        guard side.metres > 0 else { return bar }
        return bar + " " + String(localized: "\(FriendsText.distance(side.metres)) walked and run.")
    }
}
