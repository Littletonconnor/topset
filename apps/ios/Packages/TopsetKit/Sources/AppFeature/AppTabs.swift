import DesignSystem
import History
import Home
import Logging
import Programs
import Settings
import Store
import SwiftData
import SwiftUI

/// The floating Liquid Glass tab bar, one navigation stack per tab, and the
/// live workout over everything. Features ask to go somewhere by naming a
/// route; this view decides what that opens, so features never depend on
/// each other.
struct AppTabs: View {
    let athlete: Athlete
    let version: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection: AppTab = .home
    @State private var workout: Workout?

    var body: some View {
        TabView(selection: $selection) {
            Tab(AppTab.home.title, systemImage: AppTab.home.symbol, value: .home) {
                HomeScreen(onRoute: open)
            }
            Tab(AppTab.programs.title, systemImage: AppTab.programs.symbol, value: .programs) {
                ProgramsScreen()
            }
            Tab(AppTab.history.title, systemImage: AppTab.history.symbol, value: .history) {
                HistoryScreen()
            }
            Tab(AppTab.you.title, systemImage: AppTab.you.symbol, value: .you) {
                SettingsScreen(version: version, syncStatus: sync.status)
            }
        }
        .fullScreenCover(item: $workout) { workout in
            WorkoutFlow(workout: workout, athlete: athlete) { close() }
        }
        .onAppear {
            // A workout left running when the app was closed opens again.
            workout = WorkoutLog(context: context).activeWorkout()
            sync.schedule()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { sync.schedule(after: .zero) }
        }
    }

    func open(_ route: HomeRoute) {
        let log = WorkoutLog(context: context)
        switch route {
        case .startWorkout: workout = log.start()
        case .resumeWorkout: workout = log.activeWorkout()
        case .programs: selection = .programs
        }
    }

    private func close() {
        workout = nil
        sync.schedule()
    }
}
