import DesignSystem
import Store
import SwiftUI

/// Before the steps for an AI app: what it will see of the lifter's
/// training and which company makes it, asked once per app on this phone.
/// Nothing reaches the app until the lifter allows it here and then approves
/// the connection on Topset's page.
struct AIShareConsentScreen: View {
    let client: AIClient
    let onAllow: () -> Void
    /// Back to choosing an app, or past connecting during setup.
    let onDecline: () -> Void
    let declineTitle: LocalizedStringKey

    var body: some View {
        List {
            SetupTitle(
                title: Text(verbatim: title), subtitle: Text(verbatim: subtitle), scene: "handstand-hold",
                client: client.rawValue)
            Section {
                PrimerRow(
                    "Workouts", detail: "Every set, with load, reps and RPE",
                    systemImage: "figure.strengthtraining.traditional")
                PrimerRow("Programs and notes", detail: "Your plan, drafts and check-ins", systemImage: "list.bullet")
                PrimerRow(
                    "Goals and settings", detail: "Experience, limits, equipment and units", systemImage: "target")
                PrimerRow("Body", detail: "Body weight and measurements", systemImage: "scalemass")
            } header: {
                SectionLabel(verbatim: "\(client.name) will see")
            } footer: {
                Text(verbatim: footer)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton("Allow", action: onAllow)
                Button(declineTitle, action: onDecline)
                    .font(.topsetHeadline)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    private var title: String {
        client == .other ? "Share your training with your AI app?" : "Share your training with \(client.name)?"
    }

    private var subtitle: String {
        if let maker = client.maker {
            return "\(client.name) is made by \(maker). Topset sends it your training only once you allow it here."
        }
        return "Your AI app is made by another company. Topset sends it your training only once you allow it here."
    }

    private var footer: String {
        let owner = client.maker.map { "\($0)'s" } ?? "That company's"
        return "Apple Health sleep, heart rate and HRV go only if you tick Health when you approve the connection. "
            + "\(owner) privacy policy covers what it does with your data. "
            + "Change what it sees or disconnect any time in You › AI connections."
    }
}
