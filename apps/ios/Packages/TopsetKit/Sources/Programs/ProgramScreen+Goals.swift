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
        followRows
    }

    /// What this program leads to: what's next, its goals, a muscle to bring up and a friend to train with.
    @ViewBuilder private var followRows: some View {
        // A week done early is still this week, so its goals stay in reach.
        let isPast = isWeekOver && week != currentWeek
        let next = isPast ? nil : lastWeek
        let goals = !isPast && showsGoalsRow
        let muscle = !isPast && showsBringUp
        let friend = program.isInUse && !isPhaseAhead
        if next?.nextBlock != nil || goals || muscle || friend {
            VStack(spacing: 0) {
                if let next, let block = next.nextBlock {
                    PageRow(
                        "What’s next?",
                        detail: Self.nextLine(block, answered: ProgramBook(context: context).answer(to: block) != nil)
                    ) { onRoute(.week(next)) }
                }
                if goals {
                    if next?.nextBlock != nil { PageRow.divider }
                    PageRow("Goals", detail: goalsText) { showingGoals = true }
                }
                if muscle {
                    if next?.nextBlock != nil || goals { PageRow.divider }
                    PageRow(bringUp.title, detail: bringUp.detail) { onRoute(.bringUp(programID: program.id)) }
                }
                if friend {
                    if next?.nextBlock != nil || goals || muscle { PageRow.divider }
                    TrainTogetherRow(program: program, onRoute: onRoute)
                }
            }
            .cardSurface()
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
