import Contracts
import DesignSystem
import Store
import SwiftUI

/// The top of a friend's workout: them doing it, from edge to edge behind the sheet's buttons, then
/// their face on the picture's lower corner and what they did.
struct FriendWorkoutHeader: View {
    let shown: FriendWorkoutRecord
    let color: PlateColor?

    @Environment(\.dynamicTypeSize) private var typeSize
    /// Their face, side to side.
    private static let face: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            let face = FriendFace(
                id: shown.athleteID, name: shown.displayName, size: Self.face, color: color)
            if typeSize.isAccessibilitySize {
                face.padding(.horizontal, Space.s4)
            } else {
                picture
                    .frame(height: 300)
                    // Their face stands on the picture's edge, at the corner the lifter leaves free.
                    .overlay(alignment: .bottomLeading) {
                        face.padding(Space.s1).background(Palette.bg, in: .circle)
                            .offset(x: Space.s4 - Space.s1, y: Self.face / 2)
                    }
                    .padding(.bottom, Self.face / 2)
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: FriendNews.headline(shown)).font(.topsetTitle1).foregroundStyle(Palette.ink)
                Text(verbatim: FriendsText.meta(minutes: shown.minutes, localDate: shown.localDate))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// The lift they did best, or their face on the trail as far as they went.
    @ViewBuilder
    private var picture: some View {
        if let metres = shown.metres {
            TrailStrip(
                walkers: [TrailWalker(id: shown.athleteID, metres: metres)], light: TrailLight(at: .now), faceSize: 40
            ) { _ in
                FriendFace(
                    id: shown.athleteID, name: shown.displayName, size: 40, color: color)
            }
        } else {
            FriendScene(workout: shown, across: 0.56, share: 0.68)
        }
    }
}

/// The best lift of a friend's workout: its top set, and the bar as they had it when they share weights.
struct FriendBestLift: View {
    let lift: FriendLiftRecord

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if lift.topSet == nil {
                // They keep their weights private: the lift itself, not a card waiting for a number.
                FriendLiftRow(lift: lift).padding(.vertical, Space.s2)
            } else {
                best
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private var best: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Space.s1) {
                if lift.newBest { NewBestMark() }
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let top = lift.topSet {
                    Text(verbatim: FriendsText.topSet(top)).numberStyle(.md).foregroundStyle(Palette.ink)
                }
            }
            .padding(Space.s4)
            if !typeSize.isAccessibilitySize { FriendLiftBar(lift: lift) }
        }
    }
}
