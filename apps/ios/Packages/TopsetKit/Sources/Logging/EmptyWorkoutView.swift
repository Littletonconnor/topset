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
        ContentUnavailableView {
            Label("Empty workout", glyph: "dumbbell")
        } description: {
            Text("Add the first exercise. It’ll show what you did last time and pre-fill the numbers.")
        } actions: {
            if let onAsk, !connections.isEmpty {
                Button("Or ask your AI for today’s session", action: onAsk)
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.accentText)
            }
        }
    }
}
