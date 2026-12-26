import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The answer after a week with nothing in the way: change nothing, the lift
/// that went up to show it, and everything else that went as it should.
public struct SteadyWeekScreen: View {
    let review: WeeklyCheckIn
    let steady: CoachSteady
    let onClose: () -> Void

    @Environment(\.modelContext) private var context

    /// Nil for a week with something to change, or nothing to show for it.
    public init?(review: WeeklyCheckIn, onClose: @escaping () -> Void) {
        guard let steady = review.steady else { return nil }
        self.review = review
        self.steady = steady
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    CoachHeader(title: CoachText.steadyTitle, lead: CoachText.steadyLead(steady))
                    CoachPicture(steady, proof: review.proof)
                    TitledSection("Everything else") { CoachFacts(CoachText.cleared(steady, in: review)) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .titleOnScroll(String(localized: "This week"))
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton("Done", action: onClose).padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
        }
        // Read once it is open: its row on Today has done its job.
        .task { ProgramBook(context: context).markRead(review) }
    }
}
