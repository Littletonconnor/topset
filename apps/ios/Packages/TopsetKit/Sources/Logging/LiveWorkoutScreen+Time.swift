import DesignSystem
import Store
import SwiftUI

/// The workout's clock, and running late: tap it, say how long is left, and the
/// sets that don't fit go. Logged sets always stay.
extension LiveWorkoutScreen {
    /// Only the clock, centred in one line: the lift is the page's title, and the
    /// workout's name is on the finish question and the Live Activity.
    @ViewBuilder var clockMenu: some View {
        let choices = practice == nil ? WorkoutLog.minutesLeft(in: workout) : []
        if choices.isEmpty, cut == nil {
            clock
        } else {
            Menu {
                Section("How long do you have left?") {
                    Button {
                        putBack()
                    } label: {
                        if cut == nil { Label("All of it", systemImage: "checkmark") } else { Text("All of it") }
                    }
                    ForEach(choices, id: \.self) { minutes in
                        Button("\(minutes) min") { shorten(to: minutes) }
                    }
                }
            } label: {
                HStack(spacing: Space.s1) {
                    clock
                    Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Palette.ink2)
                }
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
            }
            .accessibilityHint("Cuts what is left to the time you have")
        }
    }

    private var clock: some View {
        Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false)
            .font(.topsetHeadline).monospacedDigit()
            .foregroundStyle(Palette.ink)
            .multilineTextAlignment(.center)
            .frame(minWidth: 72)
            .accessibilityLabel(Text(verbatim: workout.name))
            .accessibilityValue(Text(timerInterval: workout.startedAt...Date.distantFuture, countsDown: false))
    }

    /// A second pick starts from the whole workout, so more time brings lifts back.
    private func shorten(to minutes: Int) {
        let made = Motion.animate(.layout) {
            if let cut { log.undo(cut) }
            return log.shorten(workout, to: minutes)
        }
        cut = made
        guard let made else { return }
        toast = .undo(made.headline) { putBack() }
    }

    private func putBack() {
        guard let cut else { return }
        Motion.animate(.layout) { log.undo(cut) }
        self.cut = nil
    }
}
