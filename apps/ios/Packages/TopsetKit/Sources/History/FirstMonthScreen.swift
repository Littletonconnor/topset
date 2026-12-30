import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A new lifter's first month: one lift on day 1 beside now as two pins of plates, and a line for every other lift.
/// When nothing went up yet, the workouts done and what to go for next. Every row opens the lift's page.
public struct FirstMonthScreen: View {
    /// Where History pushes it.
    struct Route: Hashable {}

    /// The other lifts shown before See all.
    private static let fewest = 3

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    /// Read once when the page opens, never in `body`.
    @State private var month: FirstMonth?
    /// "80 × 11", what each lift that didn't go up asks for next time.
    @State private var next: [String: String] = [:]
    @State private var showsAll = false
    /// The lift whose page is open.
    @State private var opened: String?
    private let today = LocalDate.string(for: .now)

    public init() {}

    public var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        let pins = month.map { FirstMonthPins.pins($0, today: today) } ?? []
        SkyPage(title: FirstMonthText.title, light: light) { place in
            SkyHeader(.plates(pins, room: PlatePins.tall), place: place, light: light, opens: open.map { .tap($0) }) {
                SkyWords(
                    eyebrow: FirstMonthText.title, title: month.map(FirstMonthText.headline) ?? " ",
                    detail: month.map { FirstMonthText.detail($0, today: today) } ?? " ")
            } ground: {
                PlatePins.Names(month == nil ? PlatePins.waiting : pins, light: light, onSelect: open)
            }
        } rest: {
            if let month, !month.others.isEmpty { others(month).padding(.top, SkyPlace.overTitle) }
        }
        .navigationDestination(item: $opened) { ExerciseScreen(exerciseID: $0) }
        .task { await load() }
    }

    private func load() async {
        let read = await FirstMonth.load(from: context.container)
        month = read
        guard let read else { return }
        Diagnostics.note(
            "first month opened", area: "history",
            [
                "workouts": .int(read.workouts),
                "went_up": .int((read.best == nil ? 0 : 1) + read.others.count(where: \.isUp)),
            ])
        // The program's weights are read on the main actor: one lift a turn, with the page already up.
        let book = ProgramBook(context: context)
        for lift in read.others where !lift.isUp {
            await Task.yield()
            guard !Task.isCancelled else { return }
            guard let stats = ExerciseStatsQuery.stats(for: lift.id, in: context) else { continue }
            next[lift.id] = NextTimeCard.target(stats, opening: book.opens(lift.id))
        }
    }

    /// The lift on the pins; weeks open nothing.
    private var open: ((String) -> Void)? {
        month?.best.map { best in { _ in opened = best.id } }
    }

    @ViewBuilder
    private func others(_ month: FirstMonth) -> some View {
        let title: LocalizedStringKey = month.best == nil ? "What moves your lifts next" : "Your other lifts"
        if showsAll || month.others.count <= Self.fewest {
            TitledSection(title) { rows(month.others) }
        } else {
            TitledSection(title, action: ("See all \(month.others.count)", { showAll() })) {
                rows(Array(month.others.prefix(Self.fewest)))
            }
        }
    }

    private func showAll() {
        Motion.animate(.layout) { showsAll = true }
    }

    private func rows(_ lifts: [FirstMonth.Lift]) -> some View {
        VStack(spacing: 0) {
            ForEach(lifts) { lift in
                if lift.id != lifts.first?.id { Divider().padding(.leading, 68) }
                Button {
                    opened = lift.id
                } label: {
                    FirstMonthRow(lift: lift, next: next[lift.id])
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }
}
