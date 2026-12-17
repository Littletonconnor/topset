import DesignSystem
import SwiftUI
import Training

/// Every session of a lift as a row: the date, a dot at the session's
/// estimated max on one scale shared by every row, and the heaviest set. A
/// green line joins the dots, so the list reads as the trend: down the list is
/// back in time. Gold is a new best estimated max, and says Record; a light
/// session keeps its row with no dot, the line passing; time off of three
/// weeks or more is a dashed Off row. VoiceOver reads each row whole and can
/// play the dots as an Audio Graph.
struct SessionDotList: View {
    let log: LiftLog
    /// "All 125 sessions", pushed when there are more sessions than rows.
    var more: String?
    var onMore: () -> Void = {}

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let geometry = DotGeometry(log: log)
        VStack(spacing: 0) {
            header(geometry)
            ForEach(Array(log.rows.enumerated()), id: \.element.id) { index, row in
                SessionDotRow(row: row, index: index, geometry: geometry, stacked: typeSize.isAccessibilitySize)
            }
            if let more {
                Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                Button(action: onMore) {
                    HStack {
                        Text(verbatim: more).foregroundStyle(.tint)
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
        .accessibilityElement(children: .contain)
        .accessibilityChartDescriptor(
            ChartAudio(
                title: String(localized: "Estimated max, each session"), measure: String(localized: "Weight"),
                points: log.rows.reversed().compactMap { row in
                    row.e1rmLb.map { ChartAudio.Point(date: row.date, value: WeightUnit.current.fromPounds($0)) }
                }
            ) { [symbol = WeightUnit.current.symbol] value in "\(decimalText(value.rounded())) \(symbol)" })
    }

    private func header(_ geometry: DotGeometry) -> some View {
        HStack(spacing: Space.s2) {
            Text("Session").frame(width: SessionDotRow.dateWidth, alignment: .leading)
            Canvas { context, size in
                for tick in geometry.ticks {
                    let x = geometry.x(display: tick, width: size.width)
                    context.draw(
                        Text(verbatim: decimalText(tick)).font(.caption2.weight(.medium)).foregroundStyle(Palette.ink3),
                        at: CGPoint(x: x, y: size.height / 2))
                }
            }
            .frame(height: 16)
            .opacity(typeSize.isAccessibilitySize ? 0 : 1)
            Text("Heaviest set").frame(width: SessionDotRow.setWidth, alignment: .trailing)
        }
        .font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
        .padding(.horizontal, Space.s4).padding(.top, Space.s3).padding(.bottom, Space.s1)
        .accessibilityHidden(true)
    }
}

/// One session: its date, its dot on the shared scale with the line to the
/// rows either side, and its heaviest set.
private struct SessionDotRow: View {
    let row: LiftLog.Row
    let index: Int
    let geometry: DotGeometry
    /// Accessibility text sizes: the date and set on one line, the track under them.
    let stacked: Bool

    static let dateWidth: CGFloat = 64
    static let setWidth: CGFloat = 96

    var body: some View {
        Group {
            if stacked {
                VStack(alignment: .leading, spacing: Space.s1) {
                    HStack(alignment: .firstTextBaseline) {
                        dateLabel
                        Spacer(minLength: Space.s2)
                        setLabel
                    }
                    track.frame(height: 28)
                }
                .padding(.vertical, Space.s2)
            } else {
                HStack(spacing: Space.s2) {
                    dateLabel.frame(width: Self.dateWidth, alignment: .leading)
                    track
                    setLabel.frame(width: Self.setWidth, alignment: .trailing)
                }
                .frame(height: isOff ? 30 : HitTarget.min)
            }
        }
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    private var isOff: Bool {
        if case .off = row.kind { return true }
        return false
    }

    @ViewBuilder
    private var dateLabel: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch row.kind {
            case .off(let weeks):
                Text(verbatim: "Off \(weeks) weeks").font(.topsetFootnote).foregroundStyle(Palette.ink3)
            case .today:
                Text("Today").font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                Text("So far").font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
            case .light, .session:
                Text(row.date, format: .dateTime.month(.abbreviated).day())
                    .font(.topsetCallout.weight(row.kind == .light ? .regular : .semibold))
                    .foregroundStyle(row.kind == .light ? Palette.ink3 : Palette.ink)
                Text(verbatim: row.kind == .light ? String(localized: "Light") : weekday)
                    .font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
            }
        }
        .lineLimit(1)
    }

    private var weekday: String {
        let thisYear = Calendar.current.isDate(row.date, equalTo: .now, toGranularity: .year)
        return thisYear ? row.date.formatted(.dateTime.weekday(.abbreviated)) : row.date.formatted(.dateTime.year())
    }

    @ViewBuilder
    private var setLabel: some View {
        if !isOff, let load = row.topLoadLb, let reps = row.topReps {
            VStack(alignment: .trailing, spacing: 0) {
                Text(verbatim: "\(loadText(load)) × \(reps)")
                    .font(.topsetCallout.weight(row.kind == .light ? .regular : .semibold)).monospacedDigit()
                    .foregroundStyle(row.kind == .light ? Palette.ink3 : Palette.ink)
                if row.isRecord {
                    Text("Record").font(.topsetMicro).foregroundStyle(Palette.ink2)
                } else if row.kind == .light {
                    Text("Light week").font(.topsetMicro.weight(.regular)).foregroundStyle(Palette.ink3)
                }
            }
            .lineLimit(1)
        }
    }

    private var track: some View {
        Canvas { context, size in
            let mid = size.height / 2
            for tick in geometry.ticks {
                let x = geometry.x(display: tick, width: size.width)
                var grid = Path()
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(grid, with: .color(Palette.separator), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            }
            let x = geometry.x(at: index, width: size.width)
            let line = StrokeStyle(lineWidth: 2, lineCap: .round, dash: isOff ? [3, 4] : [])
            if index > 0 {
                var up = Path()
                up.move(to: CGPoint(x: (x + geometry.x(at: index - 1, width: size.width)) / 2, y: 0))
                up.addLine(to: CGPoint(x: x, y: mid))
                context.stroke(up, with: .color(Palette.statusUp.opacity(0.55)), style: line)
            }
            if index < geometry.positions.count - 1 {
                var down = Path()
                down.move(to: CGPoint(x: x, y: mid))
                down.addLine(to: CGPoint(x: (x + geometry.x(at: index + 1, width: size.width)) / 2, y: size.height))
                context.stroke(down, with: .color(Palette.statusUp.opacity(0.55)), style: line)
            }
            guard row.e1rmLb != nil else { return }
            let radius: CGFloat = row.isRecord || row.kind == .today ? 7 : 5
            let dot = Path(ellipseIn: CGRect(x: x - radius, y: mid - radius, width: radius * 2, height: radius * 2))
            let fill = row.isRecord ? Palette.record : (row.kind == .today ? Palette.ink : Palette.statusUp)
            if radius > 5 { context.stroke(dot, with: .color(Palette.surface1), lineWidth: 4) }
            context.fill(dot, with: .color(fill))
        }
    }

    private var spoken: String {
        switch row.kind {
        case .off(let weeks): return "\(weeks) weeks off"
        case .light, .session, .today:
            let day = row.kind == .today ? "Today" : row.date.formatted(.dateTime.weekday(.wide).month(.wide).day())
            let set = row.topLoadLb.map { "\(loadLabel($0)) × \(row.topReps ?? 0)" } ?? ""
            let estimate = row.e1rmLb.map { ", est. max \(loadLabel($0, whole: true))" } ?? ", light week"
            return "\(day), \(set)\(estimate)\(row.isRecord ? ", record" : "")"
        }
    }
}
