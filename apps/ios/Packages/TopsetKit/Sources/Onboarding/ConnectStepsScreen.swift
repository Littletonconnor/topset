import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Connect your AI, second screen: three steps that are the same for every
/// app apart from where Topset is added. The sign-in happens in the AI app,
/// on Topset's own page; once it is approved the connection arrives on the
/// phone and this screen moves on by itself.
struct ConnectStepsScreen: View {
    let client: AIClient
    let onConnected: (AIConnection) -> Void

    @Environment(\.openURL) private var openURL
    @Environment(SyncService.self) private var sync: SyncService?
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @State private var openedAt = Date.now
    @State private var copied = 0

    var body: some View {
        List {
            SetupTitle(
                title: Text(verbatim: "Connect \(client.name)"),
                subtitle: Text(verbatim: "About a minute. Once per \(client.name) account.")
            )
            stepsSection
            waitingSection
            Section {
                ShareLink(item: client.stepsText) {
                    HStack(spacing: Space.s3) {
                        RowIcon("laptopcomputer.and.arrow.down")
                        Text("Send steps to my computer").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    }
                }
            } footer: {
                Text("Connectors are often easiest to add on a computer.")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
        .safeAreaBar(edge: .bottom) {
            if let url = client.openURL {
                PrimaryButton("Open \(client.name)", detail: nil) { openURL(url) }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
        .onChange(of: connections.count) { arrived() }
        .task { await sync?.watchConnections() }
    }

    private var stepsSection: some View {
        Section {
            step(1, title: "Copy your Topset address", detail: "It's the same for every app.") {
                addressRow
            }
            step(2, title: "Add it in \(client.name)", detail: client.whereToAdd) { EmptyView() }
            step(
                3, title: "Sign in and choose access",
                detail: "\(client.name) opens Topset's sign-in. You pick what \(client.name) can do."
            ) { EmptyView() }
        }
    }

    private var waitingSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Waiting for \(client.name)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("This screen moves on by itself once you approve.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .foregroundStyle(Palette.accentText)
                    .symbolEffect(.variableColor.iterative, options: .repeating)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// The address in its own inset box, with Copy beside it.
    private var addressRow: some View {
        HStack {
            Text(verbatim: AIClient.serverAddress)
                .font(.system(.callout, design: .monospaced, weight: .medium))
                .foregroundStyle(Palette.ink)
                .textSelection(.enabled)
            Spacer(minLength: Space.s2)
            Button(copied > 0 ? "Copied" : "Copy", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = AIClient.serverURL
                copied += 1
            }
            .buttonStyle(.pillProminent)
        }
        .padding(.leading, Space.s3)
        .padding(.trailing, Space.s1)
        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
    }

    private func step<Extra: View>(
        _ number: Int, title: String, detail: String, @ViewBuilder extra: () -> Extra
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Text(verbatim: "\(number)")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.onAccent)
                .frame(width: 26, height: 26)
                .background(Palette.accent, in: .circle)
            VStack(alignment: .leading, spacing: Space.s2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                extra()
            }
        }
        .padding(.vertical, Space.s1)
    }

    /// A connection for this app made since the screen opened.
    private func arrived() {
        let new = connections.last { $0.client == client && $0.connectedAt >= openedAt }
        if let new { onConnected(new) }
    }
}
