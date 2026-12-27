import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The athlete's photo (or initial until they set one), name and a one-line summary at the top of You, in the landscape with the lifter their goal makes them.
/// At the largest text sizes it is a plain row.
struct ProfileHeader: View {
    let athlete: Athlete

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.skyTime) private var skyTime

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        let plain = typeSize.isAccessibilitySize
        HStack(spacing: Space.s3) {
            ProfileAvatar(size: 56) {
                Text(verbatim: initial)
                    .font(.topsetTitle2)
                    .inFixedShape()
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: 56, height: 56)
                    .background(Palette.accent, in: .circle)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: name).font(.topsetTitle3).foregroundStyle(plain ? Palette.ink : light.ink)
                    // Beside the name, in the sky: at the edge the lifter stands in front of it.
                    if !plain { Chevron(on: light) }
                }
                Text(
                    verbatim: SettingsScreen.profileSummary(
                        goal: athlete.basicsAnswered ? athlete.goal : nil,
                        experience: athlete.basicsAnswered ? athlete.experience : nil, days: athlete.trainingDays.count)
                )
                .font(.topsetFootnote)
                .foregroundStyle(plain ? Palette.ink2 : light.ink)
            }
            // The lifter stands on the other side.
            .frame(maxWidth: plain ? .infinity : 176, alignment: .leading)
        }
        .padding(.vertical, Space.s1)
        .frame(maxWidth: .infinity, minHeight: plain ? nil : 118, alignment: plain ? .leading : .topLeading)
        // The list's own is grey, which the land hides.
        .overlay(alignment: .trailing) {
            if plain { Chevron.likeLinks }
        }
    }

    private var name: String {
        athlete.displayName.isEmpty ? String(localized: "Your profile") : athlete.displayName
    }

    private var initial: String {
        athlete.displayName.first.map { String($0).uppercased() } ?? "T"
    }
}

/// The header as You's first row, opening the profile.
struct ProfileHeaderRow: View {
    let athlete: Athlete

    var body: some View {
        NavigationLink(value: SettingsPage.profile) { ProfileHeader(athlete: athlete) }
            .listRowBackground(ProfileHeaderLand(goal: athlete.goal))
            .listRowSeparator(.hidden)
            .navigationLinkIndicatorVisibility(.hidden)
    }
}

/// The land behind the header. A list takes a row's background only from the
/// row itself, never from inside its link, so the list sets this one.
struct ProfileHeaderLand: View {
    let goal: Goal

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.skyTime) private var skyTime

    var body: some View {
        if typeSize.isAccessibilitySize {
            Palette.surface1
        } else {
            LiftScene(goal.liftID, light: .init(at: .now), across: 0.76)
        }
    }
}
