import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One program: its weeks, the selected week's days with their dates and
/// exercises, a waiting change from your AI, and its versions. Edit opens the
/// editor; Start begins the next planned day.
struct ProgramScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    /// Only this program's weeks, so the screen's cost doesn't grow with history.
    @Query private var workouts: [Workout]
    @State private var week = 1
    @State private var editing = false

    init(program: Program, onRoute: @escaping (ProgramsRoute) -> Void) {
        self.program = program
        self.onRoute = onRoute
        let span = program.calendar?.interval ?? DateInterval(start: .now, duration: 0)
        _workouts = Query(WorkoutQuery.completed(in: span))
    }

    var body: some View {
        let plan = program.current?.plan
        let calendar = program.calendar
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header(plan)
                if let plan {
                    WeekChips(
                        weeks: plan.weeks, current: isActive ? calendar?.currentWeek() : nil, deload: plan.deload,
                        selected: $week
                    )
                    .padding(.horizontal, -Space.s4)
                }
                if let change {
                    WaitingChange(proposal: change) { onRoute(.review(proposalID: change.id)) }
                }
                if let plan, let calendar {
                    weekDays(plan, calendar: calendar)
                }
                versions
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isActive {
                Button("Edit") { editing = true }
            }
        }
        .safeAreaBar(edge: .bottom) {
            if isActive, let next = nextDay {
                PrimaryButton("Start \(next.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(next))
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .sheet(isPresented: $editing) {
            EditProgramScreen(program: program)
        }
        .onAppear { week = calendar?.currentWeek() ?? 1 }
    }

    private var isActive: Bool { program.status == .active }

    private var change: Proposal? {
        guard isActive else { return nil }
        let now = Date.now
        return proposals.first { $0.kind == .programChange && $0.isPending(now: now) }
    }

    /// Today's day if it is still to do, else the next one this week.
    private var nextDay: ProgramDay? {
        guard let plan = program.current?.plan, let calendar = program.calendar else { return nil }
        let today = LocalDate.string(for: .now)
        let doneToday = workouts.first?.localDate == today
        let day = ProgramCalendar.day(for: .now, in: plan.days, calendar: calendar)
        guard doneToday, day?.weekday == calendar.weekday(of: .now) else { return day }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
        return ProgramCalendar.day(for: tomorrow, in: plan.days, calendar: calendar)
    }

    private func header(_ plan: ProgramSpec?) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let plan {
                let goal = plan.goal.prefix(1).uppercased() + plan.goal.dropFirst()
                SectionLabel(verbatim: "\(goal) · \(plan.weeks) weeks", accent: true)
            }
            Text(verbatim: program.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
            Text(verbatim: program.originText).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .padding(.top, Space.s2)
    }

    private func weekDays(_ plan: ProgramSpec, calendar: ProgramCalendar) -> some View {
        let deload = plan.deload?.weeks.contains(week) == true ? plan.deload : nil
        return VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(verbatim: deload == nil ? "Week \(week)" : "Week \(week) · deload")
            let done = Set(workouts.map { "\($0.localDate) \($0.name)" })
            VStack(spacing: Space.s2) {
                ForEach(plan.days) { day in
                    PlannedDayCard(
                        day: day,
                        date: day.weekday.map { calendar.date(week: week, weekday: $0) },
                        done: isDone(day, week: week, calendar: calendar, done: done),
                        deload: deload,
                        onExercise: { onRoute(.exercise(id: $0)) }
                    )
                }
            }
        }
    }

    /// - Parameter done: "2026-12-07 Push A" for each finished workout.
    private func isDone(_ day: ProgramDay, week: Int, calendar: ProgramCalendar, done: Set<String>) -> Bool {
        guard let weekday = day.weekday else { return false }
        let date = LocalDate.string(for: calendar.date(week: week, weekday: weekday))
        return done.contains("\(date) \(day.name)")
    }

    private var versions: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Versions")
            VStack(spacing: 0) {
                ForEach(program.history.prefix(4)) { version in
                    HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                        Text(verbatim: "v\(version.number)")
                            .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.accentText)
                            .frame(width: 36, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: line(version)).font(.topsetCallout).foregroundStyle(Palette.ink)
                            Text(verbatim: version.createdAt.formatted(.dateTime.day().month(.abbreviated)))
                                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(Space.s4)
                    .accessibilityElement(children: .combine)
                    Divider().padding(.leading, Space.s4)
                }
                NavigationLink(value: ProgramsPath.changeLog) {
                    HStack {
                        Text("Change log").font(.topsetCallout).foregroundStyle(Palette.ink)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(
                            Palette.ink3)
                    }
                    .padding(Space.s4)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        }
    }

    /// "Claude added laterals to Push A", "You moved legs to Monday".
    private func line(_ version: ProgramVersion) -> String {
        let summary = version.summary.prefix(1).lowercased() + version.summary.dropFirst()
        return "\(version.authorName == "You" ? "You" : version.authorName): \(summary)"
    }
}

/// One day in the selected week: its date, name and exercises.
private struct PlannedDayCard: View {
    let day: ProgramDay
    let date: Date?
    let done: Bool
    let deload: PlanDeload?
    let onExercise: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    if let date {
                        Text(verbatim: date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                            .font(.topsetFootnote).foregroundStyle(isToday ? Palette.accentText : Palette.ink2)
                    }
                    Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                }
                Spacer()
                if done {
                    Label("Done", systemImage: "checkmark")
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.ready)
                } else if isToday {
                    Text("Today").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                }
            }
            ForEach(day.prescriptions) { prescription in
                Button {
                    onExercise(prescription.exerciseID)
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(prescription.exerciseID, size: 32)
                        Text(verbatim: Catalog.name(prescription.exerciseID))
                            .font(.topsetCallout).foregroundStyle(Palette.ink)
                            .lineLimit(1)
                        Spacer(minLength: Space.s2)
                        Text(verbatim: setsText(prescription))
                            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .opacity(done ? 0.7 : 1)
    }

    private var isToday: Bool {
        date.map { Calendar.current.isDateInToday($0) } ?? false
    }

    /// The deload takes sets off: "2 × 6–8" in a deload week.
    private func setsText(_ prescription: Prescription) -> String {
        guard let deload else { return PlanText.setsAndReps(prescription) }
        var lighter = prescription
        lighter.sets = max(1, prescription.sets + deload.setsDelta)
        return PlanText.setsAndReps(lighter)
    }
}

/// A change from your AI to this program, waiting for a decision.
private struct WaitingChange: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            Image(systemName: "sparkles").foregroundStyle(Palette.accentText)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Change from \(proposal.authorName)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: proposal.title).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
            }
            Spacer(minLength: Space.s2)
            Button("Review", action: onReview)
                .buttonStyle(.bordered)
                .tint(Palette.accentText)
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).strokeBorder(Palette.accentRing))
    }
}
