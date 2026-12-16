import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Every lift you've done, like Stocks: its est. 1RM (or a hold's, carry's
/// or cardio's own best), a sparkline over three months and how far it
/// moved. Tap a lift for its page.
struct LiftsList: View {
    enum Order: String, CaseIterable, Identifiable {
        case recent = "Recent"
        case name = "A–Z"
        case improved = "Most improved"
        var id: String { rawValue }
    }

    let search: String

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(sort: \ExerciseStats.lastPerformedAt, order: .reverse) private var stats: [ExerciseStats]
    @State private var trends: [String: LiftTrend] = [:]
    @State private var order = Order.recent
    /// The lifts in the chosen order, worked out only when the search, the
    /// order, the lifts or their trends change, never on each redraw.
    @State private var shown: [ExerciseStats] = []

    /// The window the sparklines and changes cover.
    static let months = 3

    var body: some View {
        if stats.isEmpty {
            ContentUnavailableView {
                Label("Your lifts show here", systemImage: "chart.line.uptrend.xyaxis")
            } description: {
                Text("Each lift you log gets its own page: its est. 1RM, your records and every session.")
            }
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                let header =
                    typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s1)) : AnyLayout(HStackLayout())
                header {
                    HStack(spacing: Space.s1) {
                        SectionLabel(verbatim: "Est. 1RM · \(Self.months) months")
                        InfoButton(.e1rm)
                    }
                    if !typeSize.isAccessibilitySize { Spacer(minLength: Space.s2) }
                    Menu {
                        Picker("Order", selection: $order) {
                            ForEach(Order.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                        }
                    } label: {
                        HStack(spacing: 2) {
                            Text(verbatim: order.rawValue)
                            Image(systemName: "chevron.down").font(.caption.weight(.semibold))
                        }
                        .font(.topsetCallout).foregroundStyle(Palette.accentText)
                    }
                }
                VStack(spacing: 0) {
                    ForEach(Array(shown.enumerated()), id: \.element.exerciseID) { index, stat in
                        if index > 0 { Divider().overlay(Palette.separator).padding(.leading, 68) }
                        NavigationLink(value: ExerciseScreen.Route(stat.exerciseID)) {
                            LiftTrendRow(stat: stat, trend: trends[stat.exerciseID])
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
            .task(id: stats.map(\.lastPerformedAt)) {
                let start = Calendar.current.date(byAdding: .month, value: -Self.months, to: .now) ?? .distantPast
                trends = await LiftTrendQuery.load(since: start, from: context.container)
                if order == .improved { arrange() }
            }
            .onChange(of: Arrangement(search: search, order: order, ids: stats.map(\.exerciseID)), initial: true) {
                arrange()
            }
        }
    }

    /// What the order depends on, so it is worked out again only when one changes.
    private struct Arrangement: Equatable {
        let search: String
        let order: Order
        let ids: [String]
    }

    private func arrange() {
        let matching = search.isEmpty ? stats : stats.filter { $0.name.localizedStandardContains(search) }
        switch order {
        case .recent: shown = matching
        case .name: shown = matching.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .improved:
            var shares: [String: Double] = [:]
            for stat in matching { shares[stat.exerciseID] = Self.share(trends[stat.exerciseID]) }
            shown = matching.sorted {
                shares[$0.exerciseID, default: -.infinity] > shares[$1.exerciseID, default: -.infinity]
            }
        }
    }

    /// Change over the window as a share of where it started, so lifts of
    /// any size compare.
    static func share(_ trend: LiftTrend?) -> Double {
        guard let trend, let change = trend.change, let first = trend.values.first, first > 0 else { return -.infinity }
        return change / first
    }
}

/// One lift: its drawing, name and number on the left; the sparkline and
/// the change on the right.
struct LiftTrendRow: View {
    let stat: ExerciseStats
    let trend: LiftTrend?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At the accessibility sizes the trend moves under the name, so the
        // name and its figure keep the row's width instead of "Ro…".
        let large = typeSize.isAccessibilitySize
        let layout =
            large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2))
            : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            ExerciseIcon(stat.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: stat.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(large ? 3 : 1)
                Text(verbatim: Self.value(stat, trend: trend)).font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2).lineLimit(large ? 2 : 1)
            }
            if !large { Spacer(minLength: Space.s2) }
            if let trend, trend.values.count >= 2 {
                VStack(alignment: .trailing, spacing: 2) {
                    Sparkline(values: trend.values, up: (trend.change ?? 0) > 0)
                        .frame(width: 52, height: 18)
                    if let change = Self.change(trend) { ChangeLabel(change: change) }
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    /// "Est. 1RM 127 lb", "Longest hold 1:05", or "Best set 25 × 15".
    static func value(_ stat: ExerciseStats, trend: LiftTrend?) -> String {
        if let trend, let latest = trend.latest {
            if let best = trend.best { return "\(best.title) \(best.text(latest, scale: trend.scale))" }
            return "Est. 1RM \(loadLabel(latest, whole: true))"
        }
        if let best = stat.bestE1RMLb { return "Est. 1RM \(loadLabel(best, whole: true))" }
        return stat.bestSetText.map { "Best set \($0)" } ?? ""
    }

    /// "+19 lb" (green), "Same", "−3 lb" over the window.
    static func change(_ trend: LiftTrend) -> SessionChange? {
        guard let change = trend.change else { return nil }
        if let best = trend.best {
            guard let text = best.changeText(change, scale: trend.scale) else { return .same }
            return change > 0 ? .up(text) : .down(text)
        }
        let shown = WeightUnit.current.fromPounds(change).rounded()
        guard shown != 0 else { return .same }
        let size = "\(decimalText(abs(shown))) \(WeightUnit.current.symbol)"
        return shown > 0 ? .up("+\(size)") : .down("−\(size)")
    }
}

/// A small line through a lift's values, its last point as a dot.
struct Sparkline: View {
    let values: [Double]
    let up: Bool

    var body: some View {
        GeometryReader { proxy in
            let points = Self.points(values, in: proxy.size)
            let color = up ? Palette.statusUp : Palette.ink3
            ZStack {
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for point in points.dropFirst() { path.addLine(to: point) }
                }
                .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle().fill(color).frame(width: 5, height: 5).position(last)
                }
            }
        }
        .accessibilityHidden(true)
    }

    static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        guard let low = values.min(), let high = values.max(), values.count > 1 else { return [] }
        let span = max(high - low, 1)
        return values.enumerated().map { index, value in
            CGPoint(
                x: 2 + CGFloat(index) * (size.width - 4) / CGFloat(values.count - 1),
                y: size.height - 3 - CGFloat((value - low) / span) * (size.height - 6))
        }
    }
}
