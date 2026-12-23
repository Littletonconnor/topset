import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Connect your AI, second screen: first, once per app, what the app will
/// see and who makes it, with Allow; then the address in its own card with
/// Copy, and the app's three steps. The sign-in happens in the AI app, on
/// Topset's own page; once it is approved the connection arrives on the
/// phone and this screen moves on to Connected.
struct ConnectStepsScreen: View {
    let client: AIClient
    let onConnected: (AIConnection) -> Void
    /// During setup, Not now under the button moves past connecting.
    var onLater: (() -> Void)?
    /// The steps with their bold menu names, parsed once rather than on
    /// every redraw.
    private let steps: [AttributedString]

    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    /// Whether the lifter allowed sharing with this app on this phone.
    @AppStorage private var allowed: Bool
    @Environment(SyncService.self) private var sync: SyncService?
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @State private var openedAt = Date.now
    @State private var copied = 0

    init(client: AIClient, onLater: (() -> Void)? = nil, onConnected: @escaping (AIConnection) -> Void) {
        self.client = client
        self.onLater = onLater
        self.onConnected = onConnected
        self.steps = client.steps.map(Self.markdown)
        _allowed = AppStorage(wrappedValue: false, "aiShare.allowed.\(client.rawValue)")
    }

    var body: some View {
        if allowed {
            stepsList
        } else {
            AIShareConsentScreen(
                client: client,
                onAllow: {
                    allowed = true
                    Diagnostics.note("ai sharing allowed", area: "connect", ["client": .name(client.rawValue)])
                },
                onDecline: {
                    Diagnostics.note("ai sharing declined", area: "connect", ["client": .name(client.rawValue)])
                    if let onLater { onLater() } else { dismiss() }
                },
                declineTitle: onLater == nil ? "Don’t allow" : "Not now"
            )
        }
    }

    private var stepsList: some View {
        List {
            SetupTitle(
                title: Text(verbatim: "Connect \(client.name)"),
                subtitle: Text(verbatim: client.stepsSubtitle),
                scene: "farmer-s-carry", client: client.rawValue
            )
            addressSection
            stepsSection
            waitingRow
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .cue(.success, trigger: copied)
        .safeAreaBar(edge: .bottom) { dock }
        .onChange(of: connections.count) { arrived() }
        .task { await sync?.watchConnections() }
    }

    /// The address on one line, with a full-width Copy under it.
    private var addressSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    SectionLabel("Your Topset address")
                    Text(verbatim: AIClient.serverAddress)
                        .font(.system(.title2, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .textSelection(.enabled)
                }
                CardButton(copied > 0 ? "Copied" : "Copy address", .tinted) {
                    UIPasteboard.general.string = AIClient.serverURL
                    copied += 1
                }
            }
            .padding(.vertical, Space.s2)
        }
    }

    private var stepsSection: some View {
        Section {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                    StepNumber(index + 1)
                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 6 }
                    Text(step)
                        .font(.subheadline)
                        .foregroundStyle(Palette.ink)
                }
                .padding(.vertical, Space.s1)
                .listRowSeparator(.hidden)
            }
        } header: {
            SectionLabel(verbatim: client.stepsPlace)
        } footer: {
            if let note = client.stepsNote {
                Text(verbatim: note)
            }
        }
    }

    /// A quiet status line while the approval is on its way.
    private var waitingRow: some View {
        Section {
            Label {
                Text(verbatim: "Waiting for \(client.name)")
            } icon: {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .foregroundStyle(Palette.accentText)
                    .symbolEffect(.variableColor.iterative, options: .repeating)
            }
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .combine)
        }
    }

    /// Claude adds connectors from the phone; every other app is set up on a
    /// computer, so its steps go there.
    @ViewBuilder
    private var dock: some View {
        VStack(spacing: Space.s2) {
            if let url = client.openURL {
                PrimaryButton("Open \(client.name)", detail: nil) { openURL(url) }
            } else {
                PrimaryShareLink("Send to my computer", item: client.stepsText)
            }
            if let onLater {
                Button("Not now", action: onLater)
                    .font(.topsetHeadline)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    static func markdown(_ step: String) -> AttributedString {
        (try? AttributedString(markdown: step)) ?? AttributedString(step)
    }

    /// A connection for this app made since the screen opened.
    private func arrived() {
        let new = connections.last { $0.client == client && $0.connectedAt >= openedAt }
        if let new { onConnected(new) }
    }
}
