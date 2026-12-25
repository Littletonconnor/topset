import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A new lifter's first month: one lift on day 1 beside now as two stacks of
/// plates, and a line for every other lift. When nothing went up yet, the
/// workouts done and what to go for next. Every row opens the lift's page.
public struct FirstMonthScreen: View {
    /// Where History pushes it.
    struct Route: Hashable {}

    /// The other lifts shown before See all.
    private static let fewest = 3

    @Environment(\.modelContext) private var context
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
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                if let month {
                    if let best = month.best { comparison(best, in: month) } else { workouts(month) }
                    if !month.others.isEmpty { others(month) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(FirstMonthText.title)
        .navigationSubtitle(Text(verbatim: month.map { FirstMonthText.subtitle($0, today: today) } ?? ""))
        .navigationDestination(item: $opened) { ExerciseScreen(exerciseID: $0) }
        .task { await load() }
    }

    private func load() async {
        RecapOffer.markOpened(FirstMonth.openedKey)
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
            next[lift.id] = NextTimeCard.target(stats, opening: book.nextOpening(of: lift.id))
        }
    }

    /// Two stacks, and the one thing to remember under them.
    private func comparison(_ lift: FirstMonth.Lift, in month: FirstMonth) -> some View {
        Button {
            opened = lift.id
        } label: {
            picture(title: FirstMonthText.headline(month), detail: FirstMonthText.subhead(lift)) {
                ThenNowStacks(
                    then: .init(
                        value: Self.value(lift.from, of: lift), text: FirstMonthText.figure(lift.from, of: lift),
                        day: FirstMonthText.start(lift, in: month)),
                    now: .init(
                        value: Self.value(lift.now, of: lift), text: FirstMonthText.figure(lift.now, of: lift),
                        day: FirstMonthText.end(month, today: today)))
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows this lift's history")
    }

    /// A plate for each workout, week by week.
    private func workouts(_ month: FirstMonth) -> some View {
        picture(title: FirstMonthText.headline(month), detail: String(localized: "A plate for each one, week by week."))
        {
            BlockStacks(
                done: month.weeks, planned: month.weeks.max() ?? 1, easy: [], current: nil,
                light: TrailLight(at: .now)
            )
            .frame(height: ThenNowStacks.height)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func picture(title: String, detail: String, @ViewBuilder _ picture: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            picture()
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: detail).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(Space.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// The weight in the lifter's unit, or the reps of a lift that went up in reps.
    private static func value(_ mark: FirstMonth.Mark, of lift: FirstMonth.Lift) -> Double {
        if case .weight = lift.change { return WeightUnit.current.fromPounds(mark.loadLb) }
        return Double(mark.reps)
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
