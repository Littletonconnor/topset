import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// You › AI connections: the AI apps reading your training, and the address
/// any other app connects with.
struct ConnectionsScreen: View {
    let onConnect: () -> Void

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @State private var copied = 0

    var body: some View {
        Form {
            Section {
                ForEach(connections) { connection in
                    NavigationLink {
                        ConnectionScreen(connection: connection)
                    } label: {
                        HStack(spacing: Space.s3) {
                            AppTile(connection.client.rawValue, size: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: connection.displayName).font(.topsetHeadline).foregroundStyle(
                                    Palette.ink)
                                Text(verbatim: Self.detail(connection, now: .now))
                                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    }
                }
                Button(action: onConnect) {
                    HStack(spacing: Space.s3) {
                        RowIcon("plus")
                        Text(connections.isEmpty ? "Connect your AI" : "Connect another app")
                            .fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    }
                }
            } header: {
                SectionLabel("Connected")
            } footer: {
                Text(
                    "Your AI reads your training and proposes programs and changes. Every change arrives as a draft you approve."
                )
            }
            addressSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("AI connections")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
    }

    private var addressSection: some View {
        Section {
            HStack {
                Text(verbatim: AIClient.serverAddress)
                    .font(.system(.callout, design: .monospaced, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .textSelection(.enabled)
                Spacer()
                Button(copied > 0 ? "Copied" : "Copy") {
                    UIPasteboard.general.string = AIClient.serverURL
                    copied += 1
                }
                .buttonStyle(.pillProminent)
            }
        } header: {
            SectionLabel("Address")
        } footer: {
            Text(
                "Any app that supports MCP (Gemini, Grok Build and others) can connect with this address. You approve it with a sign-in."
            )
        }
    }

    /// "Read and propose · used 2 hours ago".
    static func detail(_ connection: AIConnection, now: Date) -> String {
        let access = connection.autoAcceptSessionTweaks ? "Read, propose, small tweaks automatic" : "Read and propose"
        guard let used = connection.lastUsedAt else { return "\(access) · not used yet" }
        let ago = used.formatted(.relative(presentation: .named, unitsStyle: .wide))
        return "\(access) · used \(ago)"
    }
}
