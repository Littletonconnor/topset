import Contracts
import DesignSystem
import Store
import SwiftUI

/// Everything a lift's rack opens over itself.
enum StrengthSheet: Identifiable {
    case details
    case levels(LiftStanding)
    case people(title: String, rows: [StrengthRowRecord])
    case addFriends

    var id: String {
        switch self {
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
        let colors: [String: PlateColor]
        /// Adding a friend, which Friends owns.
        let addFriends: AddFriendsLink?
        /// The lifter's details changed.
        let onSaved: () -> Void
    }

    let sheet: StrengthSheet
    let details: LifterDetails
    let actions: Actions

    var body: some View {
        switch sheet {
        case .details:
            StrengthDetailsSheet(details: details, onSaved: actions.onSaved)
        case .levels(let lift):
            StrengthLevelsSheet(lift: lift, details: details, onSaved: actions.onSaved)
        case .people(let title, let rows):
            StrengthPeopleSheet(title: title, rows: rows, colors: actions.colors)
        case .addFriends:
            actions.addFriends?.sheet()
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
