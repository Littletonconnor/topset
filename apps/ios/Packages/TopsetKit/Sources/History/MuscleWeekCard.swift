import DesignSystem
import SwiftUI
import Training

/// Your muscles this week: each group this lift works, its hard sets from
/// every lift this week against the band, and which lifts they came from.
struct MuscleWeekCard: View {
    let rows: [MuscleWeek]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                VStack(alignment: .leading, spacing: Space.s2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: row.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        Text(
                            verbatim:
                                "\(WeekSets.setsText(row.sets)) sets · aim \(Int(row.band.lowerBound))\u{2013}\(Int(row.band.upperBound))"
                        )
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                    track(row)
                    if !row.lifts.isEmpty {
                        Text(verbatim: row.lifts).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(Space.s4)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// The band shaded on a 0 to 24 track, the week's sets filled over it.
    private func track(_ row: MuscleWeek) -> some View {
        let top = max(24, row.band.upperBound + 4, row.sets)
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(Palette.statusUp.opacity(0.22))
                    .overlay(Capsule().strokeBorder(Palette.statusUp, lineWidth: 1))
                    .frame(width: width * (row.band.upperBound - row.band.lowerBound) / top)
                    .offset(x: width * row.band.lowerBound / top)
                Capsule().fill(Palette.accent).frame(width: width * min(row.sets, top) / top)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// How hard: working sets at RPE 7, 8, 9 and 10 over the range.
struct EffortCard: View {
    let effort: [(rpe: Int, sets: Int)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(effort.enumerated()), id: \.offset) { index, item in
                if index > 0 { Divider().overlay(Palette.separator) }
                VStack(spacing: 1) {
                    Text(verbatim: "\(item.sets)")
                        .font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit()
                        .foregroundStyle(item.sets == 0 ? Palette.ink2 : Palette.ink)
                    Text(verbatim: EffortScale.current.rated(Double(item.rpe))).font(.topsetFootnote).foregroundStyle(
                        Palette.ink2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .cardSurface()
    }
}

/// Weeks, newest first: the dates, the days the lift was done, its hard sets.
struct WeeksCard: View {
    let weeks: [WeekSets.Week]
    var more: Int?
    var onMore: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(weeks.enumerated()), id: \.element.id) { index, week in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                HStack(spacing: Space.s3) {
                    Text(verbatim: WeekSets.weekText(week.start)).font(.topsetBody)
                    Spacer(minLength: Space.s2)
                    Text(
                        verbatim: week.days.map { $0.formatted(.dateTime.weekday(.abbreviated)) }.joined(
                            separator: ", ")
                    )
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: week.sets == 0 ? "\u{2013}" : WeekSets.setsText(week.sets))
                        .font(.system(.headline, design: .rounded, weight: .bold)).monospacedDigit()
                        .frame(minWidth: 32, alignment: .trailing)
                }
                .foregroundStyle(week.sets == 0 ? Palette.ink2 : Palette.ink)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.min)
                .accessibilityElement(children: .combine)
            }
            if more != nil {
                Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                Button(action: onMore) {
                    HStack {
                        Text("All weeks").foregroundStyle(.tint)
                        Spacer(minLength: Space.s2)
                        Chevron()
                    }
                    .font(.topsetBody)
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: HitTarget.min)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }
}

/// Every week of a lift, from "All weeks".
struct WeeksScreen: View {
    let exerciseID: String
    let name: String
    let weeks: [WeekSets.Week]

    var body: some View {
        ScrollView {
            SceneCard(exerciseID, title: Text("^[\(weeks.count) week](inflect: true)"), size: .strip)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            WeeksCard(weeks: weeks)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: name))
        .navigationBarTitleDisplayMode(.inline)
    }
}
