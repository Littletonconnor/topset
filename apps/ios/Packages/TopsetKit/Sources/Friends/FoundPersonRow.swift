import Contracts
import DesignSystem
import SwiftUI

/// Someone in Find people: their name with Add, Asked once you have, or Friends. Hold it to hide or report the name.
struct FoundPersonRow: View {
    let person: FindPeopleRecord.Person
    let onAdd: () -> Void
    let onHide: () -> Void
    let onReport: () -> Void

    var body: some View {
        if person.standing == .friend {
            row
        } else {
            row.contextMenu {
                Button("Hide from me", systemImage: "eye.slash", action: onHide)
                Button("Report name", systemImage: "flag", role: .destructive, action: onReport)
            }
        }
    }

    private var row: some View {
        TheirFriendRow(
            person: FriendOfFriendRecord(
                athleteID: person.athleteID, displayName: person.name, standing: person.standing, mutual: person.also),
            onAdd: onAdd
        )
        .contentShape(.rect)
    }
}
