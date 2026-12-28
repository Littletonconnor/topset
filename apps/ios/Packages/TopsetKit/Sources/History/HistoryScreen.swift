import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab: your cardio in one row once you have some, what
/// you lifted lately, then every lift A to Z, each opening its page. Search
/// comes up beside the shrunken tab bar as you scroll (`LiftSearch`); the
/// calendar button in the bar pushes the month, with the days you trained and
/// each day's sets.
public struct HistoryScreen: View {
    @State private var path = NavigationPath()
    @State private var search = ""
    @State private var toast: ToastMessage?
    /// Workouts that just came in from another app: shown here with Undo, then cleared.
    @Binding private var added: HistoryImporter.Added?
    /// Set when another tab asks for the calendar; cleared once it opens.
    @Binding private var calendarAsked: Bool
    @Environment(\.modelContext) private var context
    /// Starts a workout and opens it.
    private let onStart: () -> Void
    /// Brings workouts in from another app.
    private let onImport: () -> Void
    /// A workout or run put away above the tab bar, which rides beside it once it shrinks.
    private let bottomTaken: Bool
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// A past workout's share card and Edit sets, drawn by `AppFeature`.
    private let links: PastWorkoutLinks
    /// A finished month's or year's recap, drawn by `AppFeature`.
    private let recap: (RecapPeriod) -> AnyView

    public init(
        onStart: @escaping () -> Void = {}, onImport: @escaping () -> Void = {},
        added: Binding<HistoryImporter.Added?> = .constant(nil),
        calendarAsked: Binding<Bool> = .constant(false), bottomTaken: Bool = false,
        onAgain: @escaping (Workout) -> Void = { _ in },
        links: PastWorkoutLinks = .none,
        recap: @escaping (RecapPeriod) -> AnyView = { _ in AnyView(EmptyView()) }
    ) {
        _added = added
        _calendarAsked = calendarAsked
        self.onStart = onStart
        self.onImport = onImport
        self.bottomTaken = bottomTaken
        self.links = links
        self.recap = recap
        self.onAgain = onAgain
        // Debug builds launched with `-TopsetScreen history-calendar` or
        // `history-day` open on the calendar.
        if let page = ScreenTour.page(in: "history"), ["calendar", "day"].contains(page) {
            var opened = NavigationPath()
            opened.append(HistoryCalendar.Route())
            _path = State(initialValue: opened)
        }
        // `history-runs` opens on Cardio.
        if ScreenTour.page(in: "history") == "runs" {
            var opened = NavigationPath()
            opened.append(CardioScreen.Route())
            _path = State(initialValue: opened)
        }
        // `history-bike` and `history-spin` open on a kind of cardio, with distance and without.
        if let id = ["bike": "stationary-bike", "spin": "spin-bike"][ScreenTour.page(in: "history") ?? ""] {
            var opened = NavigationPath()
            opened.append(ExerciseScreen.Route(id))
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
            .toast($toast)
            .navigationTitle("History")
            // Large beside the calendar button: a title under the bar opens shrunk when search sits under it.
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: HistoryCalendar.Route()) {
                        Label("Calendar", systemImage: "calendar")
                    }
                    .accessibilityHint("Shows the days you trained")
                }
            }
            .modifier(LiftSearch(text: $search, bottomTaken: bottomTaken))
            .navigationDestination(for: HistoryCalendar.Route.self) { route in
                HistoryCalendar(onAgain: onAgain, links: links).id(route.asked).timed(as: .calendar)
            }
            .navigationDestination(for: ImportedNamesScreen.Route.self) { _ in
                ImportedNamesScreen().timed(as: .importedNames)
            }
            .navigationDestination(for: CardioScreen.Route.self) { _ in CardioScreen().timed(as: .cardio) }
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day).timed(as: .lift)
            }
            .navigationDestination(for: RecapRoute.self) { route in recap(route.period).timed(as: .recap) }
            .navigationDestination(for: FirstMonthScreen.Route.self) { _ in
                FirstMonthScreen().timed(as: .firstMonth)
            }
        }
        .onChange(of: calendarAsked, initial: true) { openCalendar() }
        .onChange(of: added, initial: true) { showAdded() }
    }
}

extension HistoryScreen {
    /// The import on History's first page, with the way back on the bar.
    private func showAdded() {
        guard let landed = added else { return }
        added = nil
        path = NavigationPath()
        search = ""
        let count = landed.workouts
        toast = .undo(count == 1 ? String(localized: "1 workout added") : String(localized: "\(count) workouts added"))
        {
            HistoryImporter(context: context).undo(landed)
        }
    }

    /// The calendar alone on the tab, on this month, whatever page History was left on.
    private func openCalendar() {
        guard calendarAsked else { return }
        calendarAsked = false
        var opened = NavigationPath()
        opened.append(HistoryCalendar.Route(asked: .now))
        path = opened
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
