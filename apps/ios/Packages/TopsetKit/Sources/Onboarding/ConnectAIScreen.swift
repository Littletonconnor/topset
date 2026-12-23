import DesignSystem
import Store
import SwiftUI

/// Connect your AI, first screen: the lifter picks the AI app they already
/// use. Every app then gets the same steps.
struct ConnectAIScreen: View {
    let onChoose: (AIClient) -> Void
    /// Set in onboarding, where connecting can wait; nil in Settings.
    var onLater: (() -> Void)?

    var body: some View {
        List {
            SetupTitle(
                title: Text("Connect your AI"),
                subtitle: Text("Your AI reads your training and drafts changes. Programs always wait for you."),
                scene: "clean-and-jerk"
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
            } footer: {
                if onLater == nil {
                    Text("It can never change a logged set.")
                } else {
                    Text("It can never change a logged set. Connect any time in You › AI connections.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if let onLater {
                Button("Not now", action: onLater)
                    .font(.topsetHeadline)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .padding(.bottom, Space.s2)
            }
        }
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
}
