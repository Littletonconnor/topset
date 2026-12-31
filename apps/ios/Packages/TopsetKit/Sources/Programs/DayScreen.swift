import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// One day of a program in a given week: every exercise with what that week
/// asks for (sets × reps, weight or RPE, rest) and your AI's note, under a sky with its first lift beside the bar
/// loaded for it. A deload
/// week shows the lighter numbers; this week's changes show on the exercises
/// they touch and in a card above them, each undoable. An exercise's ⋯, or a
/// press and hold, changes it, then asks whether that is for this week or
/// from now on.
struct DayScreen: View {
    /// This week's day, worked out off `body`.
    struct Resolved: Equatable {
        let week: DayWeek
        let lines: [DayChangesCard.Line]
        /// One side's plates for the first lift, when it goes on a bar at a weight known now.
        var plates: [WeightPlate]?
    }

    let program: Program
    /// The day as it was when it opened; `day` follows the current version.
    let opened: ProgramDay
    let week: Int
    let onRoute: (ProgramsRoute) -> Void

    @Environment(\.modelContext) var context
    @Environment(\.skyTime) private var skyTime
    /// The workout running now: its bar above the tabs resumes it, so Start steps aside.
    @Query(WorkoutQuery.inProgress()) private var running: [Workout]
    @State var editing: DayWeek.Row?
    @State var swapping: DayWeek.Row?
    /// The exercise picked to swap in, until the lifter says how long it stays.
    @State var swap: (row: DayWeek.Row, exercise: CatalogExercise)?
    @State var asksHowLong = false
    @State var asking: AskTopic?
    @State var connectAfterAsk = false
    @State var toast: ToastMessage?
    @State var resolved: Resolved?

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
        let light = TrailLight(at: skyTime ?? .now)
        return SkyPage(title: day.name, light: light) { place in
            SkyHeader(picture(thisWeek), place: place, light: light) {
                SkyWords(eyebrow: eyebrow, title: day.name, detail: Self.detail(thisWeek, of: day))
            } ground: {
            }
        } rest: {
            if let lines = resolved?.lines, !lines.isEmpty {
                DayChangesCard(changes: lines) { undo($0) }
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                exercises(thisWeek)
                if let note = thisWeek.firstTimeNote() {
                    Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Space.s1)
                }
            }
        }
        // Before the dock, so the toast sits above Start and never on it.
        .toast($toast)
        .toolbar {
            if canAsk {
                Button("Ask your AI", systemImage: "sparkles") { asking = dayTopic }
            }
        }
        .safeAreaBar(edge: .bottom) { dock(thisWeek) }
        .task(id: resolveKey) { resolve() }
    }

    // MARK: Parts

    /// The first lift this week and the bar loaded for it, or the lift alone.
    private func picture(_ thisWeek: DayWeek) -> HeaderPicture {
        let first = thisWeek.running.first?.shown.exerciseID ?? day.prescriptions.first?.exerciseID ?? "back-squat"
        return resolved?.plates.map { .loaded(first, $0) } ?? .lifter(first)
    }

    private func exercises(_ thisWeek: DayWeek) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(thisWeek.rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().padding(.leading, DayExerciseRow.inset) }
                HStack(spacing: 0) {
                    DayExerciseRow(row: row, rest: thisWeek.whole == .rest)
                        .contentShape(.rect)
                        .onTapGesture { onRoute(.exercise(id: row.shown.exerciseID)) }
                        .contextMenu { if isActive { menuItems(row) } }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { onRoute(.exercise(id: row.shown.exerciseID)) }
                    if isActive { menu(row) }
                }
            }
        }
        .cardSurface()
    }

    /// What the ⋯ and a press and hold both offer.
    private func menuItems(_ row: DayWeek.Row) -> some View {
        DaySlotMenu(row: row, canSkip: canChangeThisWeek, canAsk: canAsk) { perform($0, on: row) }
    }

    private func menu(_ row: DayWeek.Row) -> some View {
        MoreMenu("More for \(Catalog.name(row.shown.exerciseID))", placement: .inline) { menuItems(row) }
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
                .short("Start")
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    /// "4 lifts, about 50 min", or that the whole day rests or moved this week.
    static func detail(_ thisWeek: DayWeek, of day: ProgramDay) -> String {
        let running = thisWeek.running
        var lasting = day
        lasting.prescriptions = running.map(\.shown)
        let count = running.count
        let lifts = String(
            localized: "\(count == 1 ? "1 lift" : "\(count) lifts"), about \(PlanText.minutes(lasting)) min")
        return switch thisWeek.whole {
        case .rest: wholeText(.rest)
        case .moved(let date): "\(wholeText(.moved(date)))\n\(lifts)"
        case nil: lifts
        }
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
}
