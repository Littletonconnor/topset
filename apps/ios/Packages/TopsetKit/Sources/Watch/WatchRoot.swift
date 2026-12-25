import SwiftUI
import WatchSync

/// The Watch app: today's workout to start, the workout as it runs, and how it went.
public struct WatchRoot: View {
    private let model: WristModel

    public init(model: WristModel) {
        self.model = model
    }

    public var body: some View {
        if let workout = model.workout {
            WorkoutPages(model: model, workout: workout).id(workout.id)
        } else if let summary = model.log.summary {
            SummaryScreen(model: model, summary: summary)
        } else {
            StartScreen(model: model)
        }
    }
}

/// The workout, with its controls a swipe to the right, as in Apple's Workout app.
private struct WorkoutPages: View {
    private enum Page: Hashable {
        case controls
        case workout
    }

    let model: WristModel
    let workout: WorkoutCopy
    @State private var page = Page.workout

    var body: some View {
        TabView(selection: $page) {
            Tab(value: Page.controls) {
                NavigationStack { ControlsScreen(model: model, workout: workout) { page = .workout } }
            }
            Tab(value: Page.workout) {
                NavigationStack { current }
            }
        }
        .tabViewStyle(.page)
    }

    @ViewBuilder private var current: some View {
        if let row = model.asking.flatMap({ workout.row($0) }) {
            EffortScreen(target: workout.lift(row.liftID)?.rpe) { model.rate($0) }
        } else if model.isResting, let ends = workout.restEndsAt {
            RestScreen(model: model, workout: workout, ends: ends)
        } else if let row = workout.next, let lift = workout.lift(row.liftID) {
            NextSetScreen(model: model, workout: workout, row: row, lift: lift).id(row.id)
        } else {
            AllDoneScreen { model.finish() }
        }
    }
}
