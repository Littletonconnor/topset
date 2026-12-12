import DesignSystem
import Store
import SwiftUI

/// Where am I in the block? The week, and the block as one bar of weeks.
struct ProgramWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Program", systemImage: "list.bullet.rectangle", tint: Palette.accentText, size: size,
            verdict: verdict, event: isDone
        ) {
            if let program = data.program {
                VStack(alignment: .leading, spacing: Space.s2) {
                    if program.startsOn == nil {
                        WidgetNumber(value: "Week \(program.week)", unit: "of \(program.weeks)")
                    } else {
                        WidgetNumber(value: "\(program.weeks)", unit: "weeks")
                    }
                    if size != .small { Text(program.name).font(.topsetFootnote).lineLimit(1) }
                    HStack(spacing: 3) {
                        ForEach(1...max(program.weeks, 1), id: \.self) { week in
                            Capsule().fill(week <= program.week ? Palette.accent : Palette.track).frame(height: 6)
                        }
                    }
                }
            } else {
                EmptyWidgetBody(sentence: "Start a program to see where you are in it.")
            }
        }
    }

    private var isDone: Bool {
        data.program.map { $0.week >= $0.weeks && data.sessionsThisWeek >= (data.plannedThisWeek ?? 1) } ?? false
    }

    private var verdict: Verdict? {
        guard let program = data.program else { return nil }
        if let starts = program.startsOn { return .neutral("Starts \(starts.formatted(.dateTime.weekday(.wide)))") }
        if isDone { return .up("Block done") }
        return .neutral("\(program.weeks - program.week) weeks left")
    }
}

/// Do I show up? Days lifted this month, and on medium 12 weeks of days.
struct ConsistencyWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Consistency", systemImage: "checkmark.seal.fill", tint: Palette.accentText, size: size,
            verdict: .neutral("Last 30 days")
        ) {
            if size == .small {
                WidgetNumber(value: "\(daysThisMonth)", unit: "days")
            } else {
                HStack(alignment: .top, spacing: Space.s4) {
                    WidgetNumber(value: "\(daysThisMonth)", unit: "days")
                    VStack(spacing: 3) {
                        ForEach((0..<(size == .large ? 12 : 4)).reversed(), id: \.self) { back in
                            WeekDiscs(data: data, offset: -back, letters: false).scaleEffect(0.8)
                        }
                    }
                }
            }
        }
    }

    private var daysThisMonth: Int {
        let start = data.now.addingTimeInterval(-30 * 86_400)
        return data.liftedOn.count { $0 >= LocalDate.string(for: start) }
    }
}
