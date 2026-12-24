import DesignSystem
import Store
import SwiftUI

/// Connect your AI, first screen: the lifter picks the AI app they already
/// use. Every app then gets the same steps.
struct ConnectAIScreen: View {
    let onChoose: (AIClient) -> Void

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
                Text("It can never change a logged set.")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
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
