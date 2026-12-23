import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// One day of a program in a given week: every exercise with what that week
/// asks for (sets × reps, weight or RPE, rest) and your AI's note. A deload
/// week shows the lighter numbers; this week's changes show on the exercises
/// they touch and in a card above them, each undoable. An exercise's ⋯, or a
/// press and hold, changes it for this week or from now on, or asks your AI.
struct DayScreen: View {
    /// This week's day, worked out off `body`.
    struct Resolved: Equatable {
        let week: DayWeek
        let lines: [DayChangesCard.Line]
    }

    let program: Program
    /// The day as it was when it opened; `day` follows the current version.
    let opened: ProgramDay
    let week: Int
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) var context
    /// The workout running now: its bar above the tabs resumes it, so Start steps aside.
    @Query(WorkoutQuery.inProgress()) private var running: [Workout]
    @State var options: DayWeek.Row?
    @State var pending: (action: DaySlotSheet.Action, row: DayWeek.Row)?
    @State var adjusting: Prescription?
    @State var editing: Prescription?
    @State var swapping: SwapRequest?
    @State var asking: AskTopic?
    @State var connectAfterAsk = false
    @State var toast: ToastMessage?
    @State var resolved: Resolved?
    @State private var held = 0

    init(program: Program, day: ProgramDay, week: Int, onRoute: @escaping (ProgramsRoute) -> Void) {
        self.program = program
        opened = day
        self.week = week
        self.onRoute = onRoute
    }

    /// The day in the program's current version, so a change from now on shows at once.
    var day: ProgramDay {
        program.current?.plan.days.first { $0.dayKey == opened.dayKey } ?? opened
    }

    var body: some View {
        editSheets(page)
    }

    private var page: some View {
        let thisWeek = resolved?.week ?? DayWeek(day: opened, deload: nil, changes: [])
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header(thisWeek)
                if let lines = resolved?.lines, !lines.isEmpty {
                    DayChangesCard(changes: lines) { undo($0) }
                }
                exercises(thisWeek)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(day.name)
        .background(Palette.bg)
        // Before the dock, so the toast sits above Start and never on it.
        .toast($toast)
        .toolbar {
            if canAsk {
                Button("Ask your AI", systemImage: "sparkles") { asking = dayTopic }
            }
        }
        .safeAreaBar(edge: .bottom) { dock(thisWeek) }
        .task(id: resolveKey) { resolve() }
        .cue(.lightTap, trigger: held)
        .sheet(item: $options, onDismiss: runPending) { row in
            DaySlotSheet(
                row: row, thisWeek: canChangeThisWeek ? week : nil, fromNowOn: fromNowOn, canAsk: canAsk
            ) { pending = ($0, row) }
        }
    }

    // MARK: Parts

    private func header(_ thisWeek: DayWeek) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: eyebrow).font(.topsetCallout).foregroundStyle(Palette.ink2)
            Text(verbatim: day.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                .strikethrough(thisWeek.whole == .rest, color: Palette.ink3)
                .accessibilityAddTraits(.isHeader)
            if let whole = thisWeek.whole {
                Text(verbatim: Self.wholeText(whole))
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .padding(.top, Space.s1)
            }
        }
    }

    private func exercises(_ thisWeek: DayWeek) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(thisWeek.rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().padding(.leading, Space.s4 + 48 + Space.s3) }
                HStack(alignment: .top, spacing: 0) {
                    DayExerciseRow(row: row, rest: thisWeek.whole == .rest)
                        .contentShape(.rect)
                        .onTapGesture { onRoute(.exercise(id: row.shown.exerciseID)) }
                        .onLongPressGesture(minimumDuration: 0.4) { hold(row) }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { onRoute(.exercise(id: row.shown.exerciseID)) }
                        .accessibilityAction(named: "Options") { hold(row) }
                    if isActive { menu(row) }
                }
            }
        }
        .cardSurface()
    }

    /// The same choices as the sheet a press and hold opens.
    private func menu(_ row: DayWeek.Row) -> some View {
        MoreMenu("More for \(Catalog.name(row.shown.exerciseID))", placement: .inline) {
            DaySlotMenu(
                row: row, thisWeek: canChangeThisWeek ? week : nil, changesProgram: fromNowOn != nil, canAsk: canAsk
            ) { perform($0, on: row) }
        }
        // The circle's middle sits on the middle of the exercise's name.
        .padding(.top, Space.s1)
        .padding(.leading, -Space.s3)
        .padding(.trailing, Space.s2)
    }

    @ViewBuilder
    private func dock(_ thisWeek: DayWeek) -> some View {
        VStack(spacing: Space.s2) {
            if isActive, running.isEmpty, thisWeek.whole != .rest {
                PrimaryButton("Start \(day.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(day))
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    /// "Rest day this week", "Moved to Fri, Dec 18 this week".
    static func wholeText(_ whole: DayWeek.Whole) -> String {
        switch whole {
        case .rest: return String(localized: "Rest day this week")
        case .moved(let date):
            let day = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            return String(localized: "Moved to \(day) this week")
        }
    }

    private func hold(_ row: DayWeek.Row) {
        guard isActive else { return }
        held += 1
        options = row
    }
}
