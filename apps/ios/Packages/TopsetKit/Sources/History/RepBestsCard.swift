import DesignSystem
import SwiftUI
import Training

/// The best weight at each rep count the lifter has done, on one shared
/// scale: a ring where it was a year ago, a dot where it is now, and the green
/// bar between them is what the year added. A record from the last five weeks
/// is gold and says New. The record nearest to falling closes the card.
struct RepBestsCard: View {
    let bests: LiftBests

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let low = WeightUnit.current.fromPounds(bests.scale.lowerBound)
        let high = WeightUnit.current.fromPounds(bests.scale.upperBound)
        let ticks = LiftLog.ticks(low...high)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                Text("Reps").frame(width: Self.repsWidth, alignment: .leading)
                Canvas { context, size in
                    for tick in ticks {
                        context.draw(
                            Text(verbatim: decimalText(tick)).font(.caption2.weight(.medium))
                                .foregroundStyle(Palette.ink3),
                            at: CGPoint(x: Self.x(tick, low: low, high: high, width: size.width), y: size.height / 2))
                    }
                }
                .frame(height: 16)
                Text("Best").frame(width: Self.valueWidth, alignment: .trailing)
            }
            .font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
            .padding(.horizontal, Space.s4).padding(.top, Space.s3).padding(.bottom, Space.s1)
            .accessibilityHidden(true)
            ForEach(Array(bests.rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                rowView(row, low: low, high: high, ticks: ticks)
            }
            legend
            if let next = bests.nextText {
                Divider().overlay(Palette.separator)
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Image(systemName: "trophy.fill").foregroundStyle(Palette.record).accessibilityHidden(true)
                    Text(verbatim: next.title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                    Text(verbatim: next.detail).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    static let repsWidth: CGFloat = 84
    static let valueWidth: CGFloat = 84

    static func x(_ value: Double, low: Double, high: Double, width: CGFloat) -> CGFloat {
        9 + (width - 18) * (value - low) / max(high - low, 1)
    }

    private func rowView(_ row: LiftBests.RepRow, low: Double, high: Double, ticks: [Double]) -> some View {
        let unit = WeightUnit.current
        let now = unit.fromPounds(row.loadLb)
        let then = row.yearAgoLb.map { unit.fromPounds($0) }
        let label = VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "\(row.reps) reps").font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
            Text(verbatim: dateText(row))
                .font(.topsetMicro.weight(row.isNew ? .semibold : .regular))
                .foregroundStyle(row.isNew ? Palette.ink : Palette.ink3)
        }
        let value = VStack(alignment: .trailing, spacing: 0) {
            Text(verbatim: loadLabel(row.loadLb)).font(.topsetCallout.weight(.semibold)).monospacedDigit()
                .foregroundStyle(Palette.ink)
            if let then {
                let gain = now - then
                Text(verbatim: gain > 0 ? "+\(decimalText(gain)) in a year" : String(localized: "Same as a year ago"))
                    .font(.topsetMicro.weight(.regular))
                    .foregroundStyle(gain > 0 ? Palette.statusUp : Palette.ink3)
            }
        }
        let track = trackView(now: now, then: then, isNew: row.isNew, scale: (low, high, ticks))
        return Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s1) {
                    HStack(alignment: .firstTextBaseline) {
                        label
                        Spacer(minLength: Space.s2)
                        value
                    }
                    track.frame(height: 24)
                }
                .padding(.vertical, Space.s2)
            } else {
                HStack(spacing: Space.s2) {
                    label.frame(width: Self.repsWidth, alignment: .leading)
                    track
                    value.frame(width: Self.valueWidth, alignment: .trailing)
                }
                .frame(minHeight: 46)
            }
        }
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken(row)))
    }

    private func trackView(
        now: Double, then: Double?, isNew: Bool, scale: (low: Double, high: Double, ticks: [Double])
    ) -> some View {
        let (low, high, ticks) = scale
        return Canvas { context, size in
            let mid = size.height / 2
            for tick in ticks {
                let x = Self.x(tick, low: low, high: high, width: size.width)
                var grid = Path()
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(grid, with: .color(Palette.separator), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            }
            let nowX = Self.x(now, low: low, high: high, width: size.width)
            if let then {
                let thenX = Self.x(then, low: low, high: high, width: size.width)
                if then < now {
                    var bar = Path()
                    bar.move(to: CGPoint(x: thenX, y: mid))
                    bar.addLine(to: CGPoint(x: nowX, y: mid))
                    context.stroke(
                        bar, with: .color(Palette.statusUp.opacity(0.35)),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round))
                }
                let ring = Path(ellipseIn: CGRect(x: thenX - 5, y: mid - 5, width: 10, height: 10))
                context.fill(ring, with: .color(Palette.surface1))
                context.stroke(ring, with: .color(Palette.ink3), lineWidth: 2)
            }
            let radius: CGFloat = isNew ? 7 : 6
            let dot = Path(ellipseIn: CGRect(x: nowX - radius, y: mid - radius, width: radius * 2, height: radius * 2))
            context.stroke(dot, with: .color(Palette.surface1), lineWidth: 3)
            context.fill(dot, with: .color(isNew ? Palette.record : Palette.statusUp))
        }
    }
}

extension RepBestsCard {
    /// "New · Nov 16", or "Oct 12, 2025" from an earlier year.
    fileprivate func dateText(_ row: LiftBests.RepRow) -> String {
        let thisYear = Calendar.current.isDate(row.date, equalTo: .now, toGranularity: .year)
        let day = row.date.formatted(
            thisYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
        return row.isNew ? "New · \(day)" : day
    }

    fileprivate func spoken(_ row: LiftBests.RepRow) -> String {
        let then = row.yearAgoLb.map { ", a year ago \(loadLabel($0))" } ?? ""
        return "\(row.reps) reps: best \(loadLabel(row.loadLb)), \(dateText(row))\(then)"
    }

    fileprivate var legend: some View {
        HStack(spacing: Space.s3) {
            if bests.rows.contains(where: { $0.yearAgoLb != nil }) {
                key(Circle().strokeBorder(Palette.ink3, lineWidth: 2), "A year ago")
            }
            key(Circle().fill(Palette.statusUp), "Now")
            if bests.rows.contains(where: \.isNew) {
                key(Circle().fill(Palette.record), "New in the last 5 weeks")
            }
        }
        .font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
        .padding(.horizontal, Space.s4).padding(.top, Space.s1).padding(.bottom, Space.s3)
        .accessibilityHidden(true)
    }

    fileprivate func key(_ mark: some View, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: Space.s1) {
            mark.frame(width: 10, height: 10)
            Text(text)
        }
    }
}
