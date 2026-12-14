import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Connect your AI, last screen: it worked, a first prompt to try, and the
/// one-time offer to accept small tweaks automatically, off by default.
struct ConnectedScreen: View {
    let connectionID: String
    let onContinue: () -> Void
    let onConnectAnother: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query private var matches: [AIConnection]
    @State private var autoAccept = false
    @State private var copied = 0

    init(connectionID: String, onContinue: @escaping () -> Void, onConnectAnother: @escaping () -> Void) {
        self.connectionID = connectionID
        self.onContinue = onContinue
        self.onConnectAnother = onConnectAnother
        _matches = Query(filter: #Predicate<AIConnection> { $0.id == connectionID })
    }

    var body: some View {
        if let connection = matches.first {
            content(connection)
        }
    }

    private func content(_ connection: AIConnection) -> some View {
        Form {
            Section {
                EmptyView()
            } header: {
                Image(glyph: "checkmark.circle.fill")
                    .font(.largeTitle)
                    .imageScale(.large)
                    .foregroundStyle(Palette.accentText)
                    .accessibilityHidden(true)
                    .listRowInsets(EdgeInsets())
            }
            SetupTitle(
                title: Text(verbatim: "\(connection.displayName) is connected"),
                subtitle: Text("Ask it about your training. Its drafts wait here for your OK.")
            )
            promptSection(connection)
            if !connection.offeredAutoAccept {
                autoAcceptSection
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: copied)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton("Continue") { finish(connection, then: onContinue) }
                Button("Connect another app") { finish(connection, then: onConnectAnother) }
                    .font(.topsetHeadline)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    private func promptSection(_ connection: AIConnection) -> some View {
        let client = connection.client
        return Section {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(verbatim: "“\(client.firstPrompt)”")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                askButton(client)
            }
            .padding(.vertical, Space.s2)
        } header: {
            SectionLabel("Try it")
        }
    }

    /// Claude and ChatGPT open a new chat with the prompt typed in; Gemini
    /// takes no prompt in its link, so it is copied first; a desktop app
    /// gets the prompt to paste.
    @ViewBuilder
    private func askButton(_ client: AIClient) -> some View {
        let prompt = client.firstPrompt
        switch client.askStyle {
        case .prefilled:
            CardButton(verbatim: "Ask \(client.name)", .gray) {
                if let url = client.askURL(prompt: prompt) { openURL(url) }
            }
            .leading(AIMark(client: client.rawValue, size: 24))
        case .copyAndOpen:
            CardButton(verbatim: "Copy prompt and open \(client.name)", .gray) {
                copy(prompt)
                if let url = client.askURL(prompt: prompt) { openURL(url) }
            }
            .leading(AIMark(client: client.rawValue, size: 24))
        case .copyOnly:
            CardButton(copied > 0 ? "Copied" : "Copy prompt", .gray) { copy(prompt) }
        }
    }

    private func copy(_ prompt: String) {
        UIPasteboard.general.string = prompt
        copied += 1
    }

    private var autoAcceptSection: some View {
        Section {
            Toggle(isOn: $autoAccept) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Accept small tweaks automatically")
                    Text("Only one-off changes to a day's workout. Programs always wait for you.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
        } footer: {
            Text("Change it any time in You › AI connections.")
        }
    }

    /// Records the answer to the offer, once, then moves on.
    private func finish(_ connection: AIConnection, then next: () -> Void) {
        if !connection.offeredAutoAccept {
            Profile(context: context).answerAutoAcceptOffer(autoAccept, for: connection)
        }
        next()
    }
}
