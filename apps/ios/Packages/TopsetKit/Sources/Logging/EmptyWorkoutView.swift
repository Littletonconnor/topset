import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A workout with no lifts yet: Add exercise in the dock is the one action.
/// Started without a program day and with an AI connected, a link under it
/// asks that AI for today's session. Its own view, so the connection query
/// never redraws the workout.
struct EmptyWorkoutView: View {
    /// Nil on a program day, whose toolbar already asks about the day.
    let onAsk: (() -> Void)?

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]

    var body: some View {
        VStack(spacing: Space.s4) {
            SceneCard(
                "barbell-bench-press", title: Text("What’s first?"),
                detail: Text("Each exercise shows last time and fills in today’s numbers."))
            if let onAsk, !connections.isEmpty {
                Button("Or ask your AI for today’s workout", action: onAsk)
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.accentText)
                    .frame(minHeight: HitTarget.min)
            }
        }
        .padding(Space.s4)
    }
}
