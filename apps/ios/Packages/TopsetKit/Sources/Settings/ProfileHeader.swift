import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The top of You: the lifter's photo (or initial until they set one) on a full-width sky, beside the lifter their
/// goal makes them, with their name and goal in white on the ground, clear of the hills. All of it opens the profile.
struct ProfileHeader: View {
    let athlete: Athlete
    let place: SkyPlace
    let light: TrailLight

    private static let photo: CGFloat = 84

    var body: some View {
        SkyHeader(.lifter(athlete.goal.liftID), place: place, light: light, startsBesideBar: true, isBeside: true) {
            // The words under it say the same.
            NavigationLink(value: SettingsPage.profile) { photo }.buttonStyle(.plain).accessibilityHidden(true)
        } ground: {
            NavigationLink(value: SettingsPage.profile) { words }.buttonStyle(.plain).padding(.horizontal, Space.s5)
        }
    }

    private var photo: some View {
        ProfileAvatar(size: Self.photo) {
            Image(systemName: "person.fill")
                .font(.topsetTitle2)
                .opacity(athlete.displayName.isEmpty ? 1 : 0)
                .overlay {
                    Text(verbatim: athlete.displayName.isEmpty ? "" : FriendFace.initial(athlete.displayName))
                        .font(.topsetTitle2)
                }
                .inFixedShape()
                .foregroundStyle(Palette.onAccent)
                .frame(width: Self.photo, height: Self.photo)
                .background(Palette.accent, in: .circle)
        }
        .overlay { Circle().strokeBorder(.white, lineWidth: 2) }
        .contentShape(.circle)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                Text(verbatim: name).font(.topsetLargeTitle).maxLines(1).minimumScaleFactor(0.6)
                Chevron.onGround
            }
            Text(
                verbatim: SettingsScreen.goalLine(
                    athlete.basicsAnswered ? athlete.goal : nil, days: athlete.trainingDays.count)
            )
            .font(.topsetBody)
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var name: String {
        athlete.displayName.isEmpty ? String(localized: "Your profile") : athlete.displayName
    }
}
