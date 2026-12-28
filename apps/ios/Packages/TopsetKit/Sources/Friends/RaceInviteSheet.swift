import DesignSystem
import Store
import SwiftUI

/// The invite itself: what it is, how it goes, and I'm in or Not now.
/// Either answer closes it.
struct RaceInviteSheet: View {
    let race: Race
    /// Says yes, and answers how that went.
    let join: () async -> SyncService.ChallengeAnswer
    /// Says no.
    let onDecline: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                RaceInviteCard(race: race, join: join) {
                    onDecline()
                    dismiss()
                } onJoined: {
                    dismiss()
                }
                .padding(.horizontal, Space.s4)
            }
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize || !race.more.isEmpty ? [.large] : [.fraction(0.75), .large])
    }
}
