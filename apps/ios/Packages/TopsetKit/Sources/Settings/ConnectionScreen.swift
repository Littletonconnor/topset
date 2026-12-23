import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One AI connection: since when, what it may do on its own, whether it posts
/// to Home and sees health data, its change log, and Disconnect. What it already did stays
/// attributed to it.
struct ConnectionScreen: View {
    @Bindable var connection: AIConnection
    let onChangeLog: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        Form {
            header
            abilities
            Section {
                Toggle(isOn: $connection.autoAcceptSessionTweaks) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accept small tweaks automatically").foregroundStyle(Palette.ink)
                        Text("Only one-off changes to a day's workout. Programs always wait for you.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Toggle(isOn: $connection.postsToHome) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Post findings to Today").foregroundStyle(Palette.ink)
                        Text("Short findings in one card on Today. You can pin, dismiss or silence any.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Toggle(isOn: $connection.sharesHealth) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Read health data").foregroundStyle(Palette.ink)
                        Text("Weight, resting heart rate, HRV and sleep from Apple Health")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
            Section {
                Button(action: onChangeLog) {
                    HStack {
                        SettingsLabel("Change log", symbol: "clock.arrow.circlepath")
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            disconnectSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(connection.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: connection.autoAcceptSessionTweaks) { Profile(context: context).save() }
        .onChange(of: connection.sharesHealth) { Profile(context: context).save() }
        .onChange(of: connection.postsToHome) { Profile(context: context).save() }
    }

    /// Disconnect, asking first on the button itself.
    private var disconnectSection: some View {
        Section {
            Button(role: .destructive) {
                confirming = true
            } label: {
                Text(verbatim: String(localized: "Disconnect \(connection.displayName)"))
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.alert)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
            .confirmationDialog(
                "Disconnect \(connection.displayName)?", isPresented: $confirming, titleVisibility: .visible
            ) {
                Button("Disconnect", role: .destructive) {
                    Profile(context: context).disconnect(connection)
                    dismiss()
                }
            } message: {
                Text(
                    verbatim:
                        "\(connection.displayName) stops reading your training. Programs it made stay, and you can connect again any time."
                )
            }
        }
    }

    private var header: some View {
        Section {
            VStack(spacing: Space.s2) {
                AIMark(client: connection.client.rawValue, size: 64)
                Text(verbatim: connection.displayName).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: Self.since(connection)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .accessibilityElement(children: .combine)
        }
    }

    private var abilities: some View {
        Section {
            ForEach(Self.abilities(connection.scopes)) { ability in
                SettingsLabel(ability.title, symbol: ability.symbol)
            }
        } header: {
            SectionLabel("Can")
        }
    }

    /// What the lifter allowed at sign-in, in the consent page's order. Reading
    /// is always on; Health and findings have their own switches below.
    static func abilities(_ scopes: [String]) -> [Ability] {
        let granted = [
            Ability(scope: "program:propose", title: "Propose programs and changes", symbol: "square.and.pencil"),
            Ability(scope: "log:write", title: "Log workouts you describe", symbol: "dumbbell"),
            Ability(scope: "notes:write", title: "Save check-ins and notes", symbol: "pencil"),
        ]
        return [Ability(scope: "training:read", title: "Read your training", symbol: "chart.bar.doc.horizontal")]
            + granted.filter { scopes.contains($0.scope) }
    }

    /// One row under Can: the scope that grants it, and how it reads.
    struct Ability: Identifiable {
        let scope: String
        let title: LocalizedStringKey
        let symbol: String
        var id: String { scope }
    }

    /// "Connected 2 December · last used today 07:42".
    static func since(_ connection: AIConnection, now: Date = .now, calendar: Calendar = .current) -> String {
        let connected = connection.connectedAt.formatted(.dateTime.day().month(.wide))
        guard let used = connection.lastUsedAt else {
            return String(localized: "Connected \(connected) · not used yet")
        }
        return String(localized: "Connected \(connected) · last used \(when(used, now: now, calendar: calendar))")
    }

    /// "today 07:42", "yesterday 18:10", or "2 December".
    static func when(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today \(time)") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return String(localized: "yesterday \(time)")
        }
        return date.formatted(.dateTime.day().month(.wide))
    }
}
