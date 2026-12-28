import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Friends › Blocked: everyone the lifter blocked, each with Unblock.
/// It saves on the phone at once and syncs behind it.
struct BlockedScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]

    private var blocked: [BlockedLifterRecord] { states.first?.tab.blocked ?? [] }

    var body: some View {
        Form {
            Section {
                ForEach(blocked) { person in
                    row(person)
                }
                if blocked.isEmpty {
                    Text("Nobody is blocked.")
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink2)
                }
            } footer: {
                Text("Unblock someone and either of you can add the other again. They aren’t told.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Blocked")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ person: BlockedLifterRecord) -> some View {
        SideBySide {
            Text(verbatim: person.displayName)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .maxLines(2)
        } trailing: {
            Button("Unblock") {
                FriendsBook(context: context).unblock(person.athleteID)
                sync.schedule()
            }
            .accessibilityLabel("Unblock \(person.displayName)")
        }
        .frame(minHeight: HitTarget.min)
    }
}
