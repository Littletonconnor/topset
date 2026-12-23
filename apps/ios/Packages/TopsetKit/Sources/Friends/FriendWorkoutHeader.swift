import Contracts
import DesignSystem
import Store
import SwiftUI

/// The top of a friend's workout: them doing it, and their face on the picture's edge over what they did.
struct FriendWorkoutHeader: View {
    let shown: FriendWorkoutRecord
    let color: PlateColor?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Space.s2) {
            let face = FriendFace(
                id: shown.athleteID, name: shown.displayName, size: 84, color: color)
            if typeSize.isAccessibilitySize {
                face
            } else {
                picture
                    .frame(height: 220)
                    .clipShape(.rect(cornerRadius: Radius.xl))
                    // Their face stands on the picture's edge.
                    .overlay(alignment: .bottom) {
                        face.padding(Space.s1).background(Palette.bg, in: .circle).offset(y: 46)
                    }
                    .padding(.bottom, 46)
            }
            Text(verbatim: FriendNews.headline(shown))
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(verbatim: FriendsText.meta(minutes: shown.minutes, localDate: shown.localDate))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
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
            FriendScene(workout: shown, share: 0.8)
        }
    }
}

/// The best lift of a friend's workout: its top set, and the bar as they had it when they share weights.
struct FriendBestLift: View {
    let lift: FriendLiftRecord

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }
}
