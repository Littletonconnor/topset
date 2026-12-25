import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Press and hold a day of this week: move it, let its first lifts join
/// another day, or skip it. This week only, each with Undo.
extension ProgramScreen {
    @ViewBuilder
    func dayMenu(_ day: ProgramDay, whole: DayWeek.Whole?) -> some View {
        if let moves {
            let today = Calendar.current.startOfDay(for: .now)
            if whole != .rest {
                let dates = moves.moves(for: day)
                if !dates.isEmpty {
                    Menu("Move to another day", systemImage: "calendar") {
                        ForEach(dates, id: \.self) { date in
                            Button(MissedText.menuDay(date, today: today)) { change(day, .move(to: date)) }
                        }
                    }
                }
                let joins = moves.joins(for: day)
                if !joins.isEmpty {
                    Menu("Add to another day", systemImage: "plus") {
                        ForEach(joins) { join in
                            Button {
                                change(day, .join(join))
                            } label: {
                                Text(verbatim: "\(join.day.name), \(MissedText.menuDay(join.date, today: today))")
                                Text("About \(join.extraMinutes) min more")
                            }
                        }
                    }
                }
                Button("Skip this week", systemImage: "forward.end") { change(day, .skip) }
            }
            if whole != nil {
                Button("Put it back as planned", systemImage: "arrow.uturn.backward") {
                    Motion.animate(.layout) { ProgramBook(context: context).putBack(day, in: program, week: week) }
                }
            }
        }
    }

    private func change(_ day: ProgramDay, _ fix: MissedDay.Fix) {
        let entries = Motion.animate(.layout) { ProgramBook(context: context).fix(day, fix, in: program) }
        guard !entries.isEmpty else { return }
        toast = .undo(MissedText.done(day, fix, today: .now)) { [context] in
            Motion.animate(.layout) {
                let book = ProgramBook(context: context)
                for entry in entries { book.undo(entry) }
            }
        }
    }
}
