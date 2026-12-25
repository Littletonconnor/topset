import SwiftUI
import WatchSync

/// The rest between sets: a ring that empties, and the set it leads to.
struct RestScreen: View {
    let model: WristModel
    let workout: WorkoutCopy
    let ends: Date

    private var starts: Date { ends.addingTimeInterval(-Double(max(1, workout.restSeconds))) }

    var body: some View {
        VStack(spacing: 6) {
            TimelineView(.periodic(from: starts, by: 1)) { context in
                ZStack {
                    Circle().stroke(.quaternary, lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: left(at: context.date))
                        .stroke(.tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(timerInterval: min(starts, ends)...ends, countsDown: true)
                        .font(.title.bold())
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                }
            }
            .padding(4)
            if let next = workout.upNext {
                Text(next)
                    .font(.footnote)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            HStack {
                Button("+15 s") { model.extendRest() }
                    .accessibilityLabel("15 seconds more")
                Button("Skip") { model.endRest() }
                    .handGestureShortcut(.primaryAction)
            }
        }
        .navigationTitle("Rest")
    }

    private func left(at date: Date) -> Double {
        min(1, max(0, ends.timeIntervalSince(date) / Double(max(1, workout.restSeconds))))
    }
}
