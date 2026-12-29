import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The top of You: the lifter's photo (or initial until they set one), name and goal on a full-width sky, beside
/// the lifter their goal makes them. The words open the profile.
struct ProfileHeader: View {
    let athlete: Athlete
    let place: SkyPlace
    let light: TrailLight

    private static let photo: CGFloat = 64

    var body: some View {
        SkyHeader(.lifter(athlete.goal.liftID), place: place, light: light, startsBesideBar: true, isBeside: true) {
            NavigationLink(value: SettingsPage.profile) { words }.buttonStyle(.plain)
        } ground: {
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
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
            .accessibilityHidden(true)
            .padding(.bottom, Space.s1)
            HStack(spacing: Space.s2) {
                Text(verbatim: name).font(.topsetLargeTitle).maxLines(1).minimumScaleFactor(0.6)
                Chevron(on: light)
            }
            Text(
                verbatim: SettingsScreen.goalLine(
                    athlete.basicsAnswered ? athlete.goal : nil, days: athlete.trainingDays.count)
            )
            .font(.topsetBody)
            .fixedSize(horizontal: false, vertical: true)
        }
        .onSky(light)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var name: String {
        athlete.displayName.isEmpty ? String(localized: "Your profile") : athlete.displayName
    }
}
