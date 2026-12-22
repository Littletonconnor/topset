import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab: your runs and walks in one row once you have some, what
/// you lifted lately, then every lift A to Z, each opening its page. Search sits at the bottom; the calendar button in the
/// bar pushes the month, with the days you trained and each day's sets.
public struct HistoryScreen: View {
    @State private var path = NavigationPath()
    @State private var search = ""
    /// The latest finished workout: search shows once there is something to find.
    @Query private var latest: [Workout]
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// The share card for a past workout, drawn by `AppFeature`.
    private let share: (ShareMoment) -> AnyView
    /// A finished month's or year's recap, drawn by `AppFeature`.
    private let recap: (RecapPeriod) -> AnyView

    public init(
        onAgain: @escaping (Workout) -> Void = { _ in },
        share: @escaping (ShareMoment) -> AnyView = { _ in AnyView(EmptyView()) },
        recap: @escaping (RecapPeriod) -> AnyView = { _ in AnyView(EmptyView()) }
    ) {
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
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        _latest = Query(newest)
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LiftsList(search: search)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: HistoryCalendar.Route()) {
                        Label("Calendar", systemImage: "calendar")
                    }
                    .accessibilityHint("Shows the days you trained")
                }
            }
            .modifier(LiftSearch(isOn: !latest.isEmpty, text: $search))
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

/// The search field for your lifts, under the title. A bottom bar is only for
/// screens without the tab bar, which would cover the field.
private struct LiftSearch: ViewModifier {
    let isOn: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if isOn {
            content
                .searchable(
                    text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search your lifts")
        } else {
            content
        }
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
