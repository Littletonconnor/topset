import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab. Calendar first: the month with the days you trained in
/// it and this week; tap a day for what you lifted, then a lift for its page.
/// Lifts second: a chart per main lift, stacked on the same dates, then every
/// lift you've done with its est. 1RM and how it moved, each opening its page.
public struct HistoryScreen: View {
    enum Mode: Hashable {
        case calendar, lifts
    }

    @State private var mode: Mode = .calendar
    /// The first day of the month on screen; the pager scrolls to it and sets it.
    @State private var page: Date? = HistoryMonths.start(of: .now)
    @State private var search = ""
    /// The latest finished workout, to tell a new lifter from a month off.
    @Query private var latest: [Workout]
    /// The first finished workout, where the months start.
    @Query private var earliest: [Workout]
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void
    /// A finished month's recap, drawn by `AppFeature`.
    private let recap: (Date) -> AnyView

    public init(
        onAgain: @escaping (Workout) -> Void = { _ in },
        recap: @escaping (Date) -> AnyView = { _ in AnyView(EmptyView()) }
    ) {
        self.recap = recap
        self.onAgain = onAgain
        // Debug builds launched with `-TopsetScreen history-lifts` open on the Lifts list.
        _mode = State(initialValue: ScreenTour.page(in: "history") == "lifts" ? .lifts : .calendar)
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        _latest = Query(newest)
        var oldest = WorkoutQuery.completed()
        oldest.sortBy = [SortDescriptor(\.startedAt)]
        oldest.fetchLimit = 1
        _earliest = Query(oldest)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Picker("Show", selection: $mode) {
                        Text("Calendar").tag(Mode.calendar)
                        Text("Lifts").tag(Mode.lifts)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, Space.s4)
                    switch mode {
                    case .calendar:
                        pager
                    case .lifts:
                        VStack(alignment: .leading, spacing: Space.s4) {
                            if search.isEmpty { StrengthStack() }
                            LiftsList(search: search)
                        }
                        .padding(.horizontal, Space.s4)
                    }
                }
                .padding(.bottom, Space.s6)
            }
            // A hard edge under the bar, so the range control never ghosts behind the titles.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .background(Palette.bg)
            .navigationTitle("History")
            .modifier(LiftSearch(isOn: mode == .lifts && !latest.isEmpty, text: $search))
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day)
            }
            .navigationDestination(for: MonthRecapRoute.self) { route in recap(route.month) }
        }
    }

    /// Every month from the first workout's to this one.
    private var months: [Date] {
        HistoryMonths.list(from: earliest.first?.startedAt, to: .now)
    }

    /// The months side by side, the way Photos and Weather page: the month
    /// follows the finger and settles on the one before or after when let
    /// go. It spans the screen, so a month slides off its edge, not the card's.
    private var pager: some View {
        let months = self.months
        return ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(months, id: \.self) { start in
                    MonthView(
                        month: start, isNew: latest.isEmpty, hasEarlier: start != months.first, onMove: move,
                        onAgain: onAgain
                    )
                    .padding(.horizontal, Space.s4)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.trailing)
        .scrollPosition(id: $page)
        .cue(.selection, trigger: page)
    }

    /// Moves by whole months, never past this one or before the first. The
    /// month next door slides in, as a swipe would; Today, further off, jumps.
    private func move(_ by: Int) {
        let months = self.months
        let shown = months.firstIndex(of: page ?? HistoryMonths.start(of: .now)) ?? months.count - 1
        let target = min(max(shown + by, 0), months.count - 1)
        guard target != shown, months.indices.contains(target) else { return }
        if abs(target - shown) == 1 {
            Motion.animate(.scroll) { page = months[target] }
        } else {
            page = months[target]
        }
    }
}

/// The search field for the Lifts list, only while the list shows. It sits at
/// the bottom, under the thumb, as in iOS 26's own apps.
private struct LiftSearch: ViewModifier {
    let isOn: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if isOn {
            content
                .searchable(text: $text, prompt: "Search your lifts")
                .toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar) }
        } else {
            content
        }
    }
}

#Preview {
    HistoryScreen()
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
