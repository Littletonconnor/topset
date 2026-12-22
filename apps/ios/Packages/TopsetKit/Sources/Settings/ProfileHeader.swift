import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The athlete's photo (or initial until they set one), name and a one-line summary at the top of You.
struct ProfileHeader: View {
    let athlete: Athlete

    var body: some View {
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
                Text(verbatim: athlete.displayName.isEmpty ? String(localized: "Your profile") : athlete.displayName)
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                Text(
                    verbatim: SettingsScreen.profileSummary(
                        goal: athlete.goal, experience: athlete.experience, days: athlete.trainingDays.count)
                )
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
        }
        .padding(.vertical, Space.s1)
    }

    private var initial: String {
        athlete.displayName.first.map { String($0).uppercased() } ?? "T"
    }
}
