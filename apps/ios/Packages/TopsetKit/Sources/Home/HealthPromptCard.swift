import DesignSystem
import SwiftUI

/// Where readiness will be, before Apple Health is connected: says what it
/// reads and why, and opens Health's own permission sheet.
struct HealthPromptCard: View {
    let onConnect: () -> Void

    private static let detail: LocalizedStringKey =
        "Topset reads HRV, resting heart rate, sleep and bodyweight from Apple Health, and saves your workouts there."

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel("Readiness")
                    Text("See how recovered you are")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    Text(Self.detail)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button("Connect Apple Health", systemImage: "heart.fill", action: onConnect)
                    .buttonStyle(.bordered)
                    .frame(minHeight: HitTarget.min)
            }
        }
    }
}

#Preview {
    HealthPromptCard {}
        .padding()
        .background(Palette.bg)
}
