import Contracts
import DesignSystem
import Store
import SwiftUI

/// Where am I in the block? The week and the program's name, and the block
/// as one bar of weeks. The verdict speaks only when something changes: the
/// start day, or the block done.
struct ProgramWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: WidgetType.program.title, systemImage: WidgetType.program.systemImage, tint: Palette.accentText,
            size: size,
            verdict: verdict, event: isDone, opens: true
        ) {
            if let program = data.program {
                VStack(alignment: .leading, spacing: Space.s2) {
                    if program.isEasy {
                        Text("Easy week").font(.topsetTitle2).foregroundStyle(Palette.ink)
                    } else if program.startsOn == nil {
                        WidgetNumber(value: "Week \(program.week)", unit: "of \(program.weeks)")
                    } else {
                        WidgetNumber(value: "\(program.weeks)", unit: "weeks")
                    }
                    if size != .small {
                        Text(verbatim: program.name).font(.topsetFootnote)
                            .foregroundStyle(isDone ? Palette.onRecord : Palette.ink2).lineLimit(1)
                    }
                    HStack(spacing: 3) {
                        ForEach(1...max(program.weeks, 1), id: \.self) { week in
                            Capsule().fill(week <= program.week ? Palette.accent : Palette.track).frame(height: 6)
                        }
                    }
                }
            } else {
                EmptyWidgetBody(sentence: "Start a program to see where you are in it.", outline: false)
            }
        }
    }

    private var isDone: Bool {
        data.program.map { $0.week >= $0.weeks && data.sessionsThisWeek >= (data.plannedThisWeek ?? 1) } ?? false
    }

    private var verdict: Verdict? {
        guard let program = data.program else { return nil }
        if let starts = program.startsOn { return .neutral("Starts \(starts.formatted(.dateTime.weekday(.wide)))") }
        if isDone { return .up("Program done") }
        // "Week 3 of 8" and the bar already say how far; a weeks-left line would say it a third time.
        return nil
    }
}
