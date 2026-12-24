import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What follows the selected week's days: how it went once it is over, or
/// the program's goals behind a row, and "What's next?" in the last week.
extension ProgramScreen {
    /// True for a week the lifter can look back on.
    var isWeekOver: Bool { CheckInBuilder.weeks(of: program).contains(week) }

    @ViewBuilder var weekFollowUp: some View {
        if isWeekOver {
            WeekReview(program: program, week: week, onRoute: onRoute).id(week)
        } else if showsGoalsRow || lastWeek != nil {
            VStack(spacing: 0) {
                if let lastWeek, let next = lastWeek.nextBlock {
                    PageRow(
                        "What’s next?", systemImage: "arrow.forward.circle",
                        detail: Self.nextLine(next, answered: ProgramBook(context: context).answer(to: next) != nil)
                    ) { onRoute(.whatsNext(lastWeek)) }
                }
                if lastWeek != nil, showsGoalsRow { Divider().padding(.leading, PageRow.inset) }
                if showsGoalsRow {
                    PageRow("Goals", systemImage: "flag", detail: goalsText) { showingGoals = true }
                }
            }
            .cardSurface()
        }
    }

    /// Changes when a goal is set or removed, the program's dates move, a workout is logged, or
    /// the lifter answers what's next.
    var goalsKey: [String] {
        blockGoals.compactMap(\.exerciseID) + [
            program.startedOn, "\(program.resumes.count)", "\(program.calendar?.weeks ?? 0)", "\(workouts.count)",
            "\(isActive)", "\(nextAnsweredAt)",
        ]
    }

    /// Goals once set; before that, while the program runs and has a main lift to set one on.
    private var showsGoalsRow: Bool {
        guard isActive, !startsLater, let version = program.current else { return false }
        return !blockGoals.isEmpty || !CheckInBuilder.mainLifts(version.plan).isEmpty
    }

    /// The Goals row's line, and what's next once the last week is here: both worked out off the main actor.
    func loadGoals() async {
        let end = program.calendar.map { $0.lastDate(week: program.current?.plan.lastFullWeek ?? $0.weeks) }
        let names = blockGoals.compactMap { $0.exerciseID.map(Catalog.name) }
        // The pace takes a moment: the lifts stand in for it only until the first one is here.
        if goalsText.isEmpty || names.isEmpty || currentWeek == 1 {
            goalsText = Self.goalsLine(names: names, pace: nil, by: end)
        }
        guard let currentWeek, let weeks = program.calendar?.weeks else {
            lastWeek = nil
            return
        }
        let container = context.container
        let id = program.id
        if currentWeek > 1, !names.isEmpty {
            let finished = await CheckInBuilder.build(in: container, programID: id, week: currentWeek - 1, at: .now)
            goalsText = Self.goalsLine(names: names, pace: finished?.goalsLine, by: end)
        }
        let last =
            currentWeek == weeks
            ? await CheckInBuilder.build(in: container, programID: id, week: weeks, at: .now) : nil
        lastWeek = last?.asksWhatsNext == true ? last : nil
    }

    /// "3 of 4 on pace · by January 10", the lifts before a week has finished, or the ask to set them.
    static func goalsLine(names: [String], pace: String?, by end: Date?) -> String {
        guard !names.isEmpty else { return String(localized: "A set to hit on each main lift") }
        let goals = pace ?? names.formatted(.list(type: .and))
        guard let end else { return goals }
        return String(localized: "\(goals) · by \(end.formatted(.dateTime.month(.wide).day()))")
    }

    /// "Upper Lower ends Sunday", or what the lifter chose.
    static func nextLine(_ next: BlockCheckIn, answered: Bool, now: Date = .now) -> String {
        answered
            ? String(localized: "\(next.programName) keeps going \(next.startsOn.formatted(.dateTime.weekday(.wide)))")
            : String(localized: "\(next.programName) ends \(next.endsText(now: now))")
    }
}
