import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// You › AI connections: the AI apps reading your training, the others to
/// connect, and the one address every app uses. With none connected it says
/// so first; everything in Topset still works without one.
struct ConnectionsScreen: View {
    /// Opens Connect your AI on one app's steps.
    let onConnect: (AIClient) -> Void

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @State private var copied = 0

    var body: some View {
        Form {
            if connections.isEmpty {
                emptyState
            } else {
                Section(label: "Connected") {
                    ForEach(connections) { connection in
                        NavigationLink(value: SettingsPage.connection(connection.id)) {
                            appRow(
                                client: connection.client, name: connection.displayName,
                                detail: Self.detail(connection, now: .now))
                        }
                    }
                }
            }
            Section(label: connections.isEmpty ? "Connect" : "Connect another") {
                ForEach(Self.unconnected(connections), id: \.self) { client in
                    Button {
                        onConnect(client)
                    } label: {
                        HStack {
                            appRow(client: client, name: client.title, detail: nil)
                            Spacer(minLength: 0)
                            Chevron()
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            addressSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("AI connections")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
    }

    /// No AI yet: what connecting does, above the apps to pick from.
    private var emptyState: some View {
        Section {
        } header: {
            VStack(spacing: Space.s3) {
                Image(systemName: "sparkles")
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.ink3)
                    .frame(width: 64, height: 64)
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg, style: .continuous))
                    .accessibilityHidden(true)
                Text("No AI connected")
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                Text("Connect the AI you already use. It reads your training and drafts programs for you to review.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
            .textCase(nil)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.s2)
            .accessibilityElement(children: .combine)
        }
    }

    private func appRow(client: AIClient, name: String, detail: String?) -> some View {
        HStack(spacing: Space.s3) {
            AIMark(client: client.rawValue)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .frame(minHeight: HitTarget.min)
    }

    private var addressSection: some View {
        Section {
            HStack {
                Text(verbatim: AIClient.serverAddress)
                    .font(.system(.callout, design: .monospaced, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .textSelection(.enabled)
                Spacer()
                Button(copied > 0 ? "Copied" : "Copy", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = AIClient.serverURL
                    copied += 1
                }
                .buttonStyle(.pillProminent)
            }
        } header: {
            SectionLabel("Address")
        } footer: {
            Text("The same for every app. Paste it as a custom connector.")
        }
    }

    /// The apps not connected yet, in the usual order. "Another app" always
    /// stays, since any number of other apps can connect.
    static func unconnected(_ connections: [AIConnection]) -> [AIClient] {
        let connected = Set(connections.map(\.client))
        return AIClient.allCases.filter { $0 == .other || !connected.contains($0) }
    }

    /// "Last used today 07:42 · auto-accept off".
    static func detail(_ connection: AIConnection, now: Date, calendar: Calendar = .current) -> String {
        let autoAccept =
            connection.autoAcceptSessionTweaks
            ? String(localized: "auto-accept on") : String(localized: "auto-accept off")
        guard let used = connection.lastUsedAt else {
            return String(localized: "Not used yet · \(autoAccept)")
        }
        return String(
            localized: "Last used \(ConnectionScreen.when(used, now: now, calendar: calendar)) · \(autoAccept)")
    }
}
