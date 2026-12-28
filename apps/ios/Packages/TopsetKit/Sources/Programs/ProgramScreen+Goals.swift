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
    var isWeekOver: Bool { week <= doneThrough || CheckInBuilder.weeks(of: program).contains(week) }

    @ViewBuilder var weekFollowUp: some View {
        // The last week keeps asking what's next until it is over.
        if isWeekOver, week != currentWeek || lastWeek == nil {
            WeekReview(program: program, week: week, onRoute: onRoute).id(week)
        }
        // A week done early is still this week, so its goals stay in reach.
        if isWeekOver, week != currentWeek {
            EmptyView()
        } else if showsGoalsRow || lastWeek != nil || showsBringUp {
            VStack(spacing: 0) {
                if let lastWeek, let next = lastWeek.nextBlock {
                    PageRow(
                        "What’s next?", systemImage: "arrow.forward.circle",
                        detail: Self.nextLine(next, answered: ProgramBook(context: context).answer(to: next) != nil)
                    ) { onRoute(.week(lastWeek)) }
                }
                if lastWeek != nil, showsGoalsRow { Divider().padding(.leading, PageRow.inset) }
                if showsGoalsRow {
                    PageRow("Goals", systemImage: "flag", detail: goalsText) { showingGoals = true }
                }
                if showsBringUp {
                    if lastWeek != nil || showsGoalsRow { Divider().padding(.leading, PageRow.inset) }
                    bringUpRow
                }
            }
            .cardSurface()
        }
    }

    /// Six weeks on one muscle: the offer, or how far along it is.
    private var bringUpRow: some View {
        PageRow(bringUp.title, systemImage: "arrow.up.circle", detail: bringUp.detail) {
            onRoute(.bringUp(programID: program.id))
        }
    }

    /// What going back to a muscle's best number changed, with Undo.
    func ownSetsNotice(_ taken: OwnSetsMemory.Taken) -> some View {
        let words = OwnSetsText.done(taken)
        return Notice(
            .info, systemImage: "checkmark.circle", title: Text(verbatim: words.title),
            detail: Text(verbatim: words.detail)
        ) {
            Button("Undo") {
                ProgramBook(context: context).undo(taken)
                ownSetsTaken = nil
            }
            .buttonStyle(.pill)
        }
    }

    private var showsBringUp: Bool { isActive && !startsLater && bringUp != .none }

    /// Changes when a goal is set or removed, the program changes or its dates move, a workout is logged, or
    /// the lifter answers what's next.
    var goalsKey: [String] {
        blockGoals.compactMap(\.exerciseID) + [
            program.startedOn, "\(program.resumes.count)", "\(program.calendar?.weeks ?? 0)", "\(workouts.count)",
            "\(isActive)", "\(nextAnsweredAt)", "\(program.current?.number ?? 0)",
        ]
    }

    /// Goals once set; before that, while the program runs and has a main lift to set one on.
    private var showsGoalsRow: Bool {
        guard isActive, !startsLater, let version = program.current else { return false }
        return !blockGoals.isEmpty || !CheckInBuilder.mainLifts(version.plan).isEmpty
    }

    /// The Goals row's line, and what's next once the last week is here: both worked out off the main actor.
    func loadGoals() async {
        bringUp = BringUpRow(
            BringUpRun.current(for: program), experience: Profile(context: context).current()?.experience)
        doneThrough = CheckInBuilder(context: context).newestDone(of: program)
        ownSetsTaken = isActive ? ProgramBook(context: context).ownSetsTaken(in: program) : nil
        if showsGoalsRow {
            await ProgramBook(context: context).setMissingGoals()
            if let goals = await CheckInBuilder.goals(in: context.container, programID: program.id, at: .now) {
                goalsText = GoalText.summary(goals)
            }
        }
        guard let currentWeek, let weeks = program.calendar?.weeks else {
            lastWeek = nil
            return
        }
        let container = context.container
        let id = program.id
        let last =
            currentWeek == weeks
            ? await CheckInBuilder.build(in: container, programID: id, week: weeks, at: .now) : nil
        lastWeek = last?.asksWhatsNext == true ? last : nil
    }

    /// "Upper Lower ends Sunday", or what the lifter chose.
    static func nextLine(_ next: BlockCheckIn, answered: Bool, now: Date = .now) -> String {
        answered
            ? String(localized: "\(next.programName) keeps going \(next.startsOn.formatted(.dateTime.weekday(.wide)))")
            : String(localized: "\(next.programName) ends \(next.endsText(now: now))")
    }
}

/// What the program says about bringing up a muscle: the offer, or how far along it is.
enum BringUpRow: Equatable {
    case none
    case offer
    case running(BringUpRun)

    /// In a lifter's first year everything grows on the same plan, so nothing needs bringing up yet.
    init(_ run: BringUpRun?, experience: Experience?) {
        self = run.map(BringUpRow.running) ?? (experience == .new ? .none : .offer)
    }

    var title: String.LocalizationValue {
        guard case .running(let run) = self else { return "Bring up a muscle" }
        return "\(BringUpText.progress(run))"
    }

    var detail: String {
        guard case .running(let run) = self else {
            return String(localized: "More sets for one or two, for \(BringUp.weeks) weeks")
        }
        return BringUpText.detail(run)
    }
}
