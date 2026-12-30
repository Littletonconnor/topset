import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Your data › Sync: whether everything reached the server, each
/// change still waiting in plain words, and Sync now. When all is sent it is
/// one calm line and the last sync time.
struct SyncScreen: View {
    let status: SyncService.Status
    var syncedAt: Date?
    /// Runs Sync now; nil in previews.
    var sync: SyncService?
    var onSignIn: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Query(sort: \OutboxEntry.createdAt, order: .reverse) private var entries: [OutboxEntry]
    /// The rows in plain words, worked out when the outbox changes rather than on every render.
    /// Nil until the first refresh; the first frame works them out directly so it never shows a wrong headline.
    @State private var cached: [SyncItem]?

    var body: some View {
        let items = cached ?? SyncItem.items(entries, in: context)
        let summary = Self.summary(status: status, items: items, syncedAt: syncedAt)
        Form {
            SceneSection(
                SceneCard(
                    "farmer-s-carry", title: Text(verbatim: summary.title),
                    detail: summary.message.isEmpty ? nil : Text(verbatim: summary.message)))
            if !items.isEmpty {
                Section(label: Self.canSend(status) ? "Waiting" : "Sends once you sign in") {
                    ForEach(items) { row($0) }
                }
            }
            if items.contains(where: { $0.state == .refused }) {
                Section {
                    NavigationLink(value: SettingsPage.feedback) {
                        SettingsLabel(
                            "Send feedback", detail: "Say what you changed and what you saw", symbol: "bubble.left")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Sync")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: Self.signature(entries), initial: true) {
            cached = SyncItem.items(entries, in: context)
        }
        .safeAreaBar(edge: .bottom) {
            button
        }
    }

    private func row(_ item: SyncItem) -> some View {
        SideBySide {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.title).foregroundStyle(Palette.ink)
                Text(verbatim: Self.detail(for: item))
                    .font(.topsetFootnote)
                    .foregroundStyle(item.state == .refused ? Palette.alert : Palette.ink2)
            }
        } trailing: {
            if Self.canSend(status), let value = Self.value(for: item.state) {
                Text(verbatim: value).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Changes when a change is added, removed, replaced, edited again or tried
    /// again: one running hash over each change, with no string built per row.
    static func signature(_ entries: [OutboxEntry]) -> Int {
        var hasher = Hasher()
        hasher.combine(entries.count)
        for entry in entries {
            hasher.combine(entry.key)
            hasher.combine(entry.revision)
            hasher.combine(entry.attempts)
            hasher.combine(entry.lastError)
        }
        return hasher.finalize()
    }

    /// The headline and line under it.
    struct Summary: Equatable {
        let title: String
        let message: String
    }

    static func summary(status: SyncService.Status, items: [SyncItem], syncedAt: Date?, now: Date = .now) -> Summary {
        let count = items.count
        let changes = count == 1 ? String(localized: "1 change") : String(localized: "\(count) changes")
        let last = syncedAt.map {
            Calendar.current.isDate($0, inSameDayAs: now)
                ? String(localized: "Last synced at \(time($0, now: now)).")
                : String(localized: "Last synced \(time($0, now: now)).")
        }
        switch status {
        case .waitingForAccount:
            return Summary(
                title: String(localized: "On this phone only"),
                message: String(localized: "Sign in to back up your training to your Topset account."))
        case .needsSignIn:
            return Summary(
                title: String(localized: "Sign in again to sync"),
                message: String(
                    localized: "Your changes are safe on this phone. They send once you sign in."))
        case .upToDate, .pending:
            break
        }
        let refused = items.filter { $0.state == .refused }.count
        if refused > 0 {
            let title =
                refused == 1
                ? String(localized: "1 change didn’t go through")
                : String(localized: "\(refused) changes didn’t go through")
            return Summary(
                title: title,
                message: refused == 1
                    ? String(localized: "It’s safe on this phone. Topset tries again tomorrow, or now with Sync now.")
                    : String(
                        localized: "They’re safe on this phone. Topset tries again tomorrow, or now with Sync now."))
        }
        if count == 0 {
            return Summary(
                title: String(localized: "Everything is synced"),
                message: [last, String(localized: "Your training is backed up to your Topset account.")]
                    .compactMap { $0 }.joined(separator: " "))
        }
        if items.contains(where: { $0.state == .offline }) {
            return Summary(
                title: String(localized: "Saved on this phone"),
                message: count == 1
                    ? String(localized: "1 change sends when you’re back online.")
                    : String(localized: "\(count) changes send when you’re back online."))
        }
        return Summary(
            title: String(localized: "Sending \(changes)"),
            message: last ?? "")
    }

    /// "3:35 PM", with its day when that isn't today: "Dec 28 at 3:35 PM".
    private static func time(_ date: Date, now: Date) -> String {
        guard !Calendar.current.isDate(date, inSameDayAs: now) else {
            return date.formatted(date: .omitted, time: .shortened)
        }
        return date.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }

    /// "Workout · changed 3:35 PM", or why the server turned it down.
    static func detail(for item: SyncItem, now: Date = .now) -> String {
        let what =
            item.state == .refused
            ? String(localized: "didn’t go through")
            : String(localized: "changed \(time(item.changedAt, now: now))")
        guard let kind = item.kind else { return what.prefix(1).uppercased() + what.dropFirst() }
        return "\(kind) · \(what)"
    }

    /// Whether changes can leave the phone: without a sign-in none is sending, so no row says it is.
    static func canSend(_ status: SyncService.Status) -> Bool {
        switch status {
        case .waitingForAccount, .needsSignIn: false
        case .upToDate, .pending: true
        }
    }

    /// What the change is doing now, beside it.
    static func value(for state: SyncItem.State) -> String? {
        switch state {
        case .sending: String(localized: "Sending")
        case .offline: String(localized: "Waiting")
        case .retrying: String(localized: "Retrying")
        case .refused: nil
        }
    }
}

extension SyncScreen {
    /// Sync now, or the sign-in it needs first.
    @ViewBuilder
    private var button: some View {
        if !Self.canSend(status) {
            PrimaryButton(status == .needsSignIn ? "Sign in again" : "Sign in", action: onSignIn)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        } else if let sync {
            PrimaryButton(sync.isSyncing ? "Syncing…" : "Sync now") {
                Diagnostics.note("sync now tapped", area: "sync", ["waiting": .int(entries.count)])
                Task { await sync.syncNow() }
            }
            .disabled(sync.isSyncing)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }
}

#Preview {
    NavigationStack {
        SyncScreen(status: .upToDate, syncedAt: .now)
    }
    .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
