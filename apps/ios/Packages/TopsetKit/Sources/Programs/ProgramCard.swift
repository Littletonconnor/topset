import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The Train tab's program: the one running or about to start, where you are
/// in it, what's next, and the button that starts it. The rest of the card
/// opens the program.
struct ProgramCard: View {
    let program: Program
    /// The day up next, from `next(_:calendar:log:now:)`. The tab works it out
    /// when its workouts or the program change, so `body` only reads it.
    var next: Next?
    /// The workouts done in each week, worked out with `next`.
    var done: [Int] = []
    /// A workout is on already, so there is nothing to start.
    var isTraining = false
    /// The friends running it too; nil while the lifter runs it alone, and then nothing shows.
    var together: TogetherWeek?
    /// Every phase of a program that has several, worked out with `next`.
    var phases: ProgramPhases?
    /// Opens the phase that comes after this one.
    var onOpenNext: () -> Void = {}
    let onOpen: () -> Void
    let onStart: (ProgramDay) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onOpen) { opening.contentShape(.rect) }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Opens the program"))
            if !isTraining, let next, let title = next.startTitle {
                CardButton(verbatim: title, systemImage: "play.fill") {
                    onStart(next.planned)
                }
                .short(next.isDue ? "Start" : "Start now")
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            }
            if let phase = phases?.next(after: program) {
                Divider().padding(.horizontal, Space.s4)
                PageRow("\(phase.name) is next", detail: phase.when(), action: onOpenNext)
            }
            if let together {
                Divider().padding(.horizontal, Space.s4)
                // The row draws its own chevron; a list adds a second one past the card's edge.
                NavigationLink(value: ProgramsPath.together) { TogetherRow(week: together) }.buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(.hidden)
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// Everything that opens the program: the stacks and the day up next.
    private var opening: some View {
        let plan = program.current?.plan
        return VStack(alignment: .leading, spacing: 0) {
            if let plan, let calendar = program.calendar {
                let started = calendar.hasStarted()
                ProgramStacks(
                    plan: plan, done: done, current: phases?.current ?? (started ? calendar.currentWeek() : nil),
                    title: program.name,
                    detail: Self.phaseDetail(program.phase, calendar: calendar)
                        ?? "\(Self.eyebrow(calendar)) · \(started ? ProgramStacks.tally(done, of: plan) : meta)",
                    phases: phases)
                if let next { nextRow(next) }
            } else {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: program.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                    DottedText(verbatim: meta).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .padding(Space.s5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// "5 days a week", or "5 a week, any days".
    private var meta: String {
        let plan = program.current?.plan
        let days = plan?.days.count ?? 0
        return plan.map { ProgramCalendar.runsOnAnyDays($0.days) } == true
            ? "\(days) a week, any days" : "\(days) day\(days == 1 ? "" : "s") a week"
    }

    private func nextRow(_ next: Next) -> some View {
        let count = next.day.prescriptions.count
        let minutes = ShortWorkout.wholeMinutes(next.day)
        return HStack(spacing: Space.s3) {
            if let first = next.day.prescriptions.first { ExerciseIcon(first.exerciseID, size: 64) }
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: next.label).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: "\(opensPhase(next) ?? "\(count) exercise\(count == 1 ? "" : "s")") · ~\(minutes) min")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
    }

    /// "First day of Heavier", on the workout a later phase opens with.
    private func opensPhase(_ next: Next) -> String? {
        guard let phase = program.phase, phase.number > 1, done.allSatisfy({ $0 == 0 }),
            program.calendar?.week(of: next.date) == 1
        else { return nil }
        return String(localized: "First day of \(phase.name)")
    }

    /// "Phase 1 of 3 · week 3 of 4", or "3 phases · Starts Monday · in 2 days"; nil for a program with one.
    static func phaseDetail(_ phase: ProgramPhase?, calendar: ProgramCalendar, now: Date = .now) -> String? {
        guard let phase else { return nil }
        guard calendar.hasStarted(now: now) else {
            return String(localized: "\(phase.of) phases · \(eyebrow(calendar, now: now))")
        }
        let week = calendar.currentWeek(now: now)
        guard !calendar.isEasy(week: week) else {
            return String(localized: "Phase \(phase.number) of \(phase.of) · easy week")
        }
        return String(localized: "Phase \(phase.number) of \(phase.of) · week \(week) of \(calendar.weeks)")
    }

    /// When `next` is worked out for.
    struct Moment {
        var now = Date.now
        /// The rest and moved days of the weeks around it, so the card names the day Today does.
        var changes: [DatedChange] = []
    }

    struct Next: Equatable {
        /// The day as its workout opens, this week's changes included.
        let day: ProgramDay
        /// The day as the program has it, which is what starts: starting it
        /// makes this week's changes itself.
        let planned: ProgramDay
        let date: Date
        /// "Pull · tomorrow", "Push · first day".
        let label: String
        /// Today's own workout, or the next of a program on any days.
        let isDue: Bool

        /// "Start Pull" when it is due, "Start Pull now" ahead of its day;
        /// nil when this week leaves nothing in it to lift.
        var startTitle: String? {
            guard !day.prescriptions.isEmpty else { return nil }
            return isDue ? String(localized: "Start \(day.name)") : String(localized: "Start \(day.name) now")
        }
    }

    /// "Week 3 of 8", or "Starts Monday · in 2 days" before the first day.
    static func eyebrow(_ calendar: ProgramCalendar, now: Date = .now) -> String {
        guard calendar.hasStarted(now: now) else {
            let days =
                Calendar.current.dateComponents(
                    [.day], from: Calendar.current.startOfDay(for: now), to: calendar.firstDay
                ).day ?? 0
            let weekday = calendar.firstDay.formatted(.dateTime.weekday(.wide))
            let when = days == 1 ? "tomorrow" : "in \(days) days"
            return days >= 7
                ? "Starts \(calendar.firstDay.formatted(.dateTime.month(.abbreviated).day()))"
                : "Starts \(weekday) · \(when)"
        }
        return calendar.weekText(calendar.currentWeek(now: now))
    }

    /// The first day before the program starts; once running, today's day
    /// unless it is done this week, else the next planned day not yet done.
    static func next(
        _ plan: ProgramSpec, calendar: ProgramCalendar, log: ProgramLog, at moment: Moment
    ) -> Next? {
        let now = moment.now
        guard calendar.hasStarted(now: now) else {
            return calendar.firstSession(in: plan.days).map {
                Next(
                    day: $0.day, planned: $0.day, date: $0.date, label: "\($0.day.name) · first day", isDue: false)
            }
        }
        guard let next = calendar.upNext(plan.days, log: log, from: now, changes: moment.changes) else { return nil }
        let today = calendar.startOfDay(now)
        let ahead = Calendar.current.dateComponents([.day], from: today, to: next.date).day ?? 0
        let when =
            switch ahead {
            case 0 where ProgramCalendar.runsOnAnyDays(plan.days): "up next"
            case 0: "today"
            case 1: "tomorrow"
            case 2..<7: calendar.weekday(of: next.date).name
            default: next.date.formatted(.dateTime.month(.abbreviated).day())
            }
        return Next(
            day: next.day, planned: next.day, date: next.date, label: "\(next.day.name) · \(when)", isDue: ahead == 0)
    }
}
