import DesignSystem
import Store
import SwiftUI

/// A lighter week after two lifts stalled, from its row on Today: which lifts,
/// what changes, and the answer. Nothing changes until the lifter says so.
struct LighterWeekSheet: View {
    let offer: EarlyDeload
    /// Takes the lighter week, or puts the offer away.
    let answer: (_ take: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    SceneCard(
                        offer.exerciseIDs.first ?? "back-squat", title: Text(verbatim: offer.headline), size: .strip)
                    Text(verbatim: offer.detail).font(.topsetCallout).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if offer.week == nil {
                        CardButton("Keep this week", .gray) { reply(false) }
                    } else {
                        ButtonPair {
                            CardButton("Not now", .gray) { reply(false) }
                            CardButton("Make it lighter") { reply(true) }
                        }
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("Lighter week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium])
    }

    private func reply(_ take: Bool) {
        answer(take)
        dismiss()
    }
}
