import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Compared with: where the lift stood last time, a month, three, six months
/// and a year ago, and at the first session, each with the best set that day
/// and the estimated max added since, as a green bar and in words. A coach's
/// like-for-like look over set stretches, already worked out.
struct ComparedWithCard: View {
    /// One stretch back.
    nonisolated struct Row: Hashable, Sendable, Identifiable {
        let title: String
        let date: Date
        /// "325 × 8", the best set that session.
        let set: String?
        /// Estimated max added since then, best of three sessions; negative when lower.
        let addedLb: Double
        /// "325 × 8 · Sep 14, 2025", built with the row so the card formats nothing.
        let detail: String
        /// "+19 lb", "−3 lb", "Same".
        let added: String
        var id: String { title }
    }

    let rows: [Row]

    var body: some View {
        let most = max(rows.map(\.addedLb).max() ?? 1, 1)
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                VStack(alignment: .leading, spacing: Space.s1) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: row.title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        Text(verbatim: row.added)
                            .font(.topsetCallout.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(row.addedLb > 0 ? Palette.statusUp : Palette.ink2)
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.track)
                            Capsule().fill(Palette.statusUp)
                                .frame(width: proxy.size.width * max(0, row.addedLb) / most)
                        }
                    }
                    .frame(height: 6)
                    Text(verbatim: row.detail)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// "+19 lb", "−3 lb", "Same".
    nonisolated static func addedText(_ pounds: Double) -> String {
        let shown = WeightUnit.current.fromPounds(pounds).rounded()
        if shown == 0 { return String(localized: "Same") }
        let size = "\(decimalText(abs(shown))) \(WeightUnit.current.symbol)"
        return shown > 0 ? "+\(size)" : "−\(size)"
    }
}

nonisolated extension ComparedWithCard {
    /// The stretches back that the history reaches, newest first, each against
    /// the latest session's best of three. Nil rows are left out: a lift three
    /// weeks old has Last time and First session only.
    static func rows(_ steps: [ExerciseHistory.Step], bestSets: [String: String], now: Date = .now) -> [Row] {
        guard let latest = steps.last, steps.count > 1 else { return [] }
        let calendar = Calendar.current
        let earlier = Array(steps.dropLast())
        func at(_ months: Int) -> ExerciseHistory.Step? {
            guard let date = calendar.date(byAdding: .month, value: -months, to: now) else { return nil }
            return earlier.last { $0.date <= date }
        }
        var rows: [Row] = []
        var used = Set<String>()
        func add(_ title: String, _ step: ExerciseHistory.Step?) {
            guard let step, !used.contains(step.id) else { return }
            used.insert(step.id)
            let set = bestSets[step.id]
            let day = step.date.formatted(.dateTime.month(.abbreviated).day().year())
            let added = latest.trendLb - step.trendLb
            rows.append(
                Row(
                    title: title, date: step.date, set: set, addedLb: added,
                    detail: [set, day].compactMap { $0 }.joined(separator: " · "), added: addedText(added)))
        }
        add(String(localized: "Last time"), earlier.last)
        add(String(localized: "1 month ago"), at(1))
        add(String(localized: "3 months ago"), at(3))
        add(String(localized: "6 months ago"), at(6))
        add(String(localized: "1 year ago"), at(12))
        add(String(localized: "First session"), earlier.first)
        return rows
    }
}
