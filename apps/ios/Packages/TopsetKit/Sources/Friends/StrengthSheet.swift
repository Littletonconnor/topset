import Contracts
import DesignSystem
import Store
import SwiftUI

/// Everything the Strength screen opens over itself.
enum StrengthSheet: Identifiable {
    case search
    case details
    case levels(LiftStanding)
    case people(title: String, rows: [StrengthRowRecord])
    case addFriends

    var id: String {
        switch self {
        case .search: "search"
        case .details: "details"
        case .levels: "levels"
        case .people: "people"
        case .addFriends: "add-friends"
        }
    }
}

struct StrengthSheetView: View {
    /// What the sheets need from the screen, and what they hand back.
    struct Actions {
        let sync: SyncService
        let colors: [String: PlateColor]
        let onSignIn: () -> Void
        /// A lift picked in search.
        let onPick: (String) -> Void
        /// The lifter's details changed.
        let onSaved: () -> Void
    }

    let sheet: StrengthSheet
    let own: OwnStrength?
    let details: LifterDetails
    let actions: Actions

    var body: some View {
        switch sheet {
        case .search:
            StrengthSearchSheet(own: own?.lifts ?? [], details: details, onPick: actions.onPick)
        case .details:
            StrengthDetailsSheet(details: details, onSaved: actions.onSaved)
        case .levels(let lift):
            StrengthLevelsSheet(lift: lift, details: details, onSaved: actions.onSaved)
        case .people(let title, let rows):
            StrengthPeopleSheet(title: title, rows: rows, colors: actions.colors)
        case .addFriends:
            AddFriendsSheet(sync: actions.sync, onSignIn: actions.onSignIn)
        }
    }
}

/// Who is on a level or a lift, with everyone's level and gain.
private struct StrengthPeopleSheet: View {
    let title: String
    let rows: [StrengthRowRecord]
    let colors: [String: PlateColor]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(rows, id: \.athleteID) { row in
                StrengthRow(row: row, color: colors[row.athleteID], showsLevel: true)
                    .listRowBackground(Palette.surface1)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
