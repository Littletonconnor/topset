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
                Image(systemName: "checkmark.circle.fill")
                    .font(.largeTitle)
                    .imageScale(.large)
                    .foregroundStyle(Palette.accentText)
                    .accessibilityHidden(true)
                    .listRowInsets(EdgeInsets())
            }
            SetupTitle(
                title: Text(verbatim: "\(connection.displayName) is connected"),
                subtitle: Text(
                    "It can read your training, propose programs and save notes. You approved this just now.")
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
        Section {
            Text(verbatim: "“\(connection.client.firstPrompt)”")
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
            Button(copied > 0 ? "Copied" : "Copy prompt", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = connection.client.firstPrompt
                copied += 1
            }
        } header: {
            SectionLabel(verbatim: "Try it in \(connection.displayName)")
        }
    }

    private var autoAcceptSection: some View {
        Section {
            Toggle(isOn: $autoAccept) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Accept small tweaks automatically")
                    Text("Only one-off changes to today's workout. Programs always need your OK.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
        } footer: {
            Text("Off by default. Change it for each AI in You › AI connections.")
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
