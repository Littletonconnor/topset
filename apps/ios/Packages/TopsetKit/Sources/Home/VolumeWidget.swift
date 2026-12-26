import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Is each muscle getting enough? Each muscle's hard sets this week, or last
/// week's until this one has a workout, against the low end of its weekly
/// range: a plate on its sleeve for each set, the furthest behind first; the
/// large size lists every muscle. A tap explains what counts as a hard set.
/// Never one total across muscles, never tonnage.
struct VolumeWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    @State private var explaining = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                if let verdict {
                    PictureWords(
                        WidgetType.volume.title, [.init(verdict.words)],
                        corner: data.volumeIsLastWeek ? String(localized: "Last week") : String(localized: "This week"))
                } else {
                    PictureAsk(String(localized: "Log a workout to see each muscle’s sets fill up"))
                }
                VStack(spacing: Space.s2) {
                    ForEach(rows) { VolumeRow(volume: $0, most: most) }
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { explaining = true }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Explains which sets count"))
        .sheet(isPresented: $explaining) { InfoSheet(.weeklySets) }
    }

    private var verdict: Verdict? {
        Self.verdict(
            data.volume, isDeload: data.isDeload, isLastWeek: data.volumeIsLastWeek, isStrength: data.isStrength)
    }

    /// Ordered once when Home loads, the furthest behind first. Before the first workout, three to fill.
    private var rows: [HomeData.Volume] {
        guard data.volume.isEmpty else { return Array(data.volumeBehindFirst.prefix(size == .large ? 9 : 4)) }
        return [MuscleGroup.chest, .back, .quads].map { group in
            HomeData.Volume(
                group: PlanReview.name(group), sets: 0, target: PlanVolume.range(for: group).lowerBound)
        }
    }

    private var most: Int { rows.map { Int(max($0.sets, $0.target)) }.max() ?? 0 }

    /// What to do about the muscle furthest behind, of every muscle shown or not: "Chest needs 3 more".
    /// A deload week runs under every range on purpose, and says so instead.
    /// Until the week's first workout the card shows last week, and says what to
    /// add this one: 2 sets at most, the step that lets a muscle keep up.
    /// A strength program needs fewer sets, so its card says which range a muscle is under and asks for nothing.
    static func verdict(
        _ volume: [HomeData.Volume], isDeload: Bool = false, isLastWeek: Bool = false, isStrength: Bool = false
    ) -> Verdict? {
        guard !volume.isEmpty else { return nil }
        if isDeload { return .neutral(String(localized: "Deload week: fewer sets on purpose")) }
        let behind = volume.filter { $0.sets < $0.target }
        guard let most = behind.max(by: { $0.target - $0.sets < $1.target - $1.sets }) else {
            return .up(
                isLastWeek ? String(localized: "Every muscle got enough") : String(localized: "Every muscle on track"))
        }
        let short = Int((most.target - most.sets).rounded(.up))
        if isStrength {
            return .neutral(String(localized: "\(most.group) under the range for growth"))
        }
        if isLastWeek {
            let muscle = most.group.lowercased()
            return .neutral(
                short == 1
                    ? String(localized: "Add 1 set of \(muscle) this week")
                    : String(localized: "Add 2 sets of \(muscle) this week"))
        }
        return .neutral(
            isOne(most.group)
                ? String(localized: "\(most.group) needs \(short) more")
                : String(localized: "\(most.group) need \(short) more"))
    }

    /// Chest, back and core are one thing; arms and quads are several.
    private static func isOne(_ group: String) -> Bool {
        [MuscleGroup.chest, .back, .core].contains { PlanReview.name($0) == group }
    }
}

/// One muscle: its name, a plate for each set with pale ones still to do, and "12 of 16".
struct VolumeRow: View {
    let volume: HomeData.Volume
    /// The most plates of any row, so a plate is as wide on each.
    let most: Int

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var nameWidth: CGFloat = 82
    /// Every row's count takes the same room, so the sleeves line up.
    @ScaledMetric(relativeTo: .subheadline) private var amountWidth: CGFloat = 58

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // One under another, so neither the name nor the count is cut off.
                VStack(alignment: .leading, spacing: Space.s1) {
                    name
                    sleeve
                    amount
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: Space.s2) {
                    name.lineLimit(1).minimumScaleFactor(0.8).frame(width: nameWidth, alignment: .leading)
                    sleeve
                    amount.lineLimit(1).minimumScaleFactor(0.8).frame(width: amountWidth, alignment: .trailing)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(volume.group), sets: \(Self.amount(volume))"))
    }

    private var name: some View {
        Text(verbatim: volume.group).font(.system(.subheadline, weight: .medium)).foregroundStyle(Palette.ink)
    }

    private var sleeve: some View {
        SetSleeve(done: Int(volume.sets), target: Int(volume.target), most: most).frame(height: 22)
    }

    private var amount: some View {
        Text(verbatim: Self.amount(volume)).font(.system(.subheadline)).monospacedDigit()
            .foregroundStyle(Palette.ink2)
    }

    /// "7 of 10"; just "12" once there, or for a muscle with no floor of its own, glutes or core.
    static func amount(_ volume: HomeData.Volume) -> String {
        let sets = whole(volume.sets)
        guard volume.sets < volume.target else { return sets }
        return String(localized: "\(sets) of \(whole(volume.target))")
    }

    /// Half sets round down while short, so a sleeve never reads as full early: "7".
    static func whole(_ sets: Double) -> String { "\(Int(sets.rounded(.down)))" }
}
