import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The History tab. Lifts first: every lift you've done with its est. 1RM
/// and how it moved, each opening the lift's page. Calendar second: days
/// trained this week, month and year over the month; tap a day for what you
/// lifted, then a lift for its page.
public struct HistoryScreen: View {
    enum Mode: Hashable {
        case lifts, calendar
    }

    @State private var mode: Mode = .lifts
    @State private var month = Date.now
    @State private var search = ""
    /// The latest finished workout, to tell a new lifter from a month off.
    @Query private var latest: [Workout]
    private let calendar = Calendar.current
    /// Do this again on a past workout: the app starts it and opens the workout.
    private let onAgain: (Workout) -> Void

    public init(onAgain: @escaping (Workout) -> Void = { _ in }) {
        self.onAgain = onAgain
        // Debug builds launched with `-TopsetScreen history-day` open on the calendar's latest day.
        _mode = State(initialValue: ScreenTour.page(in: "history") == "day" ? .calendar : .lifts)
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        _latest = Query(newest)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Picker("Show", selection: $mode) {
                        Text("Lifts").tag(Mode.lifts)
                        Text("Calendar").tag(Mode.calendar)
                    }
                    .pickerStyle(.segmented)
                    switch mode {
                    case .lifts:
                        LiftsList(search: search)
                    case .calendar:
                        VStack(alignment: .leading, spacing: Space.s2) {
                            SectionLabel("Days trained")
                            CountsCard()
                        }
                        MonthView(month: month, isNew: latest.isEmpty, onMove: move, onAgain: onAgain)
                            .id(calendar.dateInterval(of: .month, for: month)?.start)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle("History")
            .modifier(LiftSearch(isOn: mode == .lifts && !latest.isEmpty, text: $search))
            .navigationDestination(for: ExerciseScreen.Route.self) { route in
                ExerciseScreen(exerciseID: route.exerciseID, day: route.day)
            }
        }
    }

    private func move(_ months: Int) {
        month = calendar.date(byAdding: .month, value: months, to: month) ?? month
    }
}

/// The search field over the Lifts list, only while the list shows.
private struct LiftSearch: ViewModifier {
    let isOn: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if isOn {
            content.searchable(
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
