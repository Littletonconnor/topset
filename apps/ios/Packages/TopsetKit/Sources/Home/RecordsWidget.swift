import Contracts
import DesignSystem
import SwiftUI

/// What did I beat? The newest record: the lift, the set, and when, gold for
/// the 24 hours after it. A tap opens that lift.
struct RecordsWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: WidgetType.records.title, systemImage: WidgetType.records.systemImage, tint: Palette.record,
            size: size, verdict: verdict, event: isFresh, opens: data.latestRecord != nil
        ) {
            if let record = data.latestRecord {
                // The set leads; the lift is its caption, shrinking before it would ever cut off.
                VStack(alignment: .leading, spacing: 2) {
                    WidgetNumber(value: size == .small ? Self.loadAndReps(record.setText) : record.setText)
                    Text(verbatim: record.name).font(.topsetFootnote).lineLimit(1)
                        .foregroundStyle(isFresh ? Palette.onRecord : Palette.ink2)
                }
            } else {
                EmptyWidgetBody(sentence: "Beat a past best and it shows here.", outline: false)
            }
        }
    }

    /// "65 × 11 @ 8" as "65 × 11".
    static func loadAndReps(_ setText: String) -> String {
        setText.components(separatedBy: " @ ").first ?? setText
    }

    private var isFresh: Bool {
        data.latestRecord.map { data.now.timeIntervalSince($0.date) < 86_400 } ?? false
    }

    /// "New record" the first day; after that the day and the month's count: "Dec 14 · 3 this month".
    private var verdict: Verdict? {
        guard let record = data.latestRecord else { return nil }
        if isFresh { return .up(String(localized: "New record")) }
        let count = data.recordsThisMonth
        return .neutral(
            count > 1 ? String(localized: "\(record.dayText) · \(count) this month") : record.dayText)
    }
}

/// Is each muscle getting enough? Each muscle's hard sets this week against
/// the low end of its weekly range, one row a muscle, the furthest behind
/// first; the large size lists every muscle. A tap explains what counts as a
/// hard set. Never one total across muscles, never tonnage.
struct VolumeWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    @State private var explaining = false

    var body: some View {
        WidgetTile(
            label: WidgetType.volume.title, systemImage: WidgetType.volume.systemImage, tint: Palette.accentText,
            size: size, corner: String(localized: "This week"), verdict: Self.verdict(data.volume), opens: true
        ) {
            if data.volume.isEmpty {
                EmptyWidgetBody(sentence: "Log a workout to see how many sets each muscle gets.", outline: false)
            } else {
                VStack(spacing: Space.s2) {
                    ForEach(Self.rows(data.volume, size: size)) { VolumeBar(volume: $0) }
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { explaining = true }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Explains what counts as a hard set"))
        .sheet(isPresented: $explaining) { InfoSheet(.weeklySets) }
    }

    /// The muscles a size has room for: three, or every muscle when large;
    /// the furthest behind first, then the most sets.
    static func rows(_ volume: [HomeData.Volume], size: WidgetSizeClass) -> [HomeData.Volume] {
        let ordered = volume.enumerated().sorted { lhs, rhs in
            let (left, right) = (lhs.element.target - lhs.element.sets, rhs.element.target - rhs.element.sets)
            return left != right ? left > right : lhs.offset < rhs.offset
        }
        .map(\.element)
        return Array(ordered.prefix(size == .large ? 9 : 3))
    }

    /// "3 more sets for chest" for the muscle furthest behind, of every muscle shown or not.
    static func verdict(_ volume: [HomeData.Volume]) -> Verdict? {
        guard !volume.isEmpty else { return nil }
        let behind = volume.filter { $0.sets < $0.target }
        guard let most = behind.max(by: { $0.target - $0.sets < $1.target - $1.sets }) else {
            return .up(String(localized: "Every muscle on track"))
        }
        let short = Int((most.target - most.sets).rounded(.up))
        let muscle = most.group.lowercased()
        return .neutral(
            short == 1
                ? String(localized: "1 more set for \(muscle)") : String(localized: "\(short) more sets for \(muscle)"))
    }
}

/// One muscle: its name, a bar that fills at the low end of its range, and
/// "7 of 10". Green once it is reached.
struct VolumeBar: View {
    let volume: HomeData.Volume

    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: volume.group).font(.topsetFootnote).foregroundStyle(Palette.ink).lineLimit(1)
                .frame(width: 84, alignment: .leading)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.track)
                    Capsule().fill(met ? Palette.statusUp : Palette.accent)
                        .frame(width: proxy.size.width * min(1, volume.sets / max(volume.target, 1)))
                }
            }
            .frame(height: 6)
            Text(verbatim: amount).font(.topsetFootnote)
                .monospacedDigit().foregroundStyle(Palette.ink2).frame(minWidth: 52, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("\(volume.group), \(Self.whole(volume.sets)) of \(Self.whole(volume.target)) hard sets"))
    }

    private var met: Bool { volume.sets >= volume.target }

    /// "7 of 10"; a muscle with no floor of its own, glutes or core, just "7".
    private var amount: String {
        volume.target > 0 ? "\(Self.whole(volume.sets)) of \(Self.whole(volume.target))" : Self.whole(volume.sets)
    }

    /// Half sets round down while short, so a bar never reads as met early: "7".
    static func whole(_ sets: Double) -> String { "\(Int(sets.rounded(.down)))" }
}
