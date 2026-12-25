import SwiftUI
import WatchSync

/// Before a workout: what today is, and Start.
struct StartScreen: View {
    let model: WristModel

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 4) {
                if let today = model.log.phone?.today {
                    Text(today.name)
                        .font(.title2.bold())
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    if let first = today.lifts.first {
                        Text("Starts with \(first)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 4)
                    if model.startFailed {
                        Text("Bring your iPhone closer and try again.").font(.footnote)
                    }
                    Button(model.isStarting ? "Starting" : "Start") { model.startWorkout() }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isStarting)
                        .handGestureShortcut(.primaryAction)
                } else {
                    Text(model.log.phone == nil ? "Open Topset on your iPhone" : "Pick a workout on your iPhone")
                        .font(.title3.bold())
                    Text("It opens here when you start it.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .navigationTitle("Today")
        }
    }
}
