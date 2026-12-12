import DesignSystem
import Store
import SwiftUI

/// Connect your AI, first screen: Topset has no chatbot, so the lifter picks
/// the AI app they already use. Every app then gets the same steps.
struct ConnectAIScreen: View {
    let onChoose: (AIClient) -> Void
    /// Set in onboarding, where connecting can wait; nil in Settings.
    var onLater: (() -> Void)?

    var body: some View {
        List {
            SetupTitle(
                title: Text("Connect your AI"),
                subtitle: Text(
                    "Topset has no chatbot. Connect the AI you already use and it can read your training, draft programs and report on progress."
                )
            )
            Section {
                ForEach(AIClient.allCases) { client in
                    Button {
                        onChoose(client)
                    } label: {
                        appRow(client)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                SectionLabel("Choose your app")
            } footer: {
                Text(
                    "Your AI can read and propose. It can never change a logged set, and nothing it drafts goes live until you accept it."
                )
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onLater {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip", action: onLater)
                }
            }
        }
        .safeAreaBar(edge: .bottom) { laterBar }
    }

    private func appRow(_ client: AIClient) -> some View {
        HStack(spacing: Space.s3) {
            AIMark(client: client.rawValue)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: client.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: client.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.ink3)
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
    }

    @ViewBuilder
    private var laterBar: some View {
        if let onLater {
            VStack(spacing: Space.s1) {
                Button("I'll do this later", action: onLater)
                    .font(.topsetHeadline)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                Text("Everything works without AI. Connect any time in You › AI connections.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink3)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }
}
