import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab: your runs and walks in one row once you have some, what
/// you lifted lately, then every lift A to Z, each opening its page. Search sits under the title; the calendar button in the
/// bar pushes the month, with the days you trained and each day's sets.
public struct HistoryScreen: View {
    @State private var path = NavigationPath()
    @State private var search = ""
    /// Starts a workout and opens it.
    private let onStart: () -> Void
    /// Brings workouts in from another app.
    private let onImport: () -> Void
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// The share card for a past workout, drawn by `AppFeature`.
    private let share: (ShareMoment) -> AnyView
    /// A finished month's or year's recap, drawn by `AppFeature`.
    private let recap: (RecapPeriod) -> AnyView

    public init(
        onStart: @escaping () -> Void = {}, onImport: @escaping () -> Void = {},
        onAgain: @escaping (Workout) -> Void = { _ in },
        share: @escaping (ShareMoment) -> AnyView = { _ in AnyView(EmptyView()) },
        recap: @escaping (RecapPeriod) -> AnyView = { _ in AnyView(EmptyView()) }
    ) {
        self.onStart = onStart
        self.onImport = onImport
        self.share = share
        self.recap = recap
        self.onAgain = onAgain
        // Debug builds launched with `-TopsetScreen history-calendar` or
        // `history-day` open on the calendar.
        if let page = ScreenTour.page(in: "history"), ["calendar", "day"].contains(page) {
            var opened = NavigationPath()
            opened.append(HistoryCalendar.Route())
            _path = State(initialValue: opened)
        }
        // `history-runs` opens on Runs and walks.
        if ScreenTour.page(in: "history") == "runs" {
            var opened = NavigationPath()
            opened.append(RunsAndWalksScreen.Route())
            _path = State(initialValue: opened)
        }
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LiftsList(search: search, onStart: onStart, onImport: onImport)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("History")
            // Large beside the calendar button: a title under the bar opens shrunk when search is always shown.
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: HistoryCalendar.Route()) {
                        Label("Calendar", systemImage: "calendar")
                    }
                    .accessibilityHint("Shows the days you trained")
                }
            }
            // Under the title because the tab bar would cover one at the bottom.
            .searchable(
                text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search your lifts"
            )
            .navigationDestination(for: HistoryCalendar.Route.self) { _ in
                HistoryCalendar(onAgain: onAgain, share: share)
            }
            .navigationDestination(for: RunsAndWalksScreen.Route.self) { _ in RunsAndWalksScreen() }
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day)
            }
            .navigationDestination(for: RecapRoute.self) { route in recap(route.period) }
        }
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
